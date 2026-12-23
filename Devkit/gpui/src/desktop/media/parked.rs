use super::{Job, Media, OpenInput, hosted, submit};
use crate::budget::{HIDDEN_PICTURE_BYTES, pixmap_bytes};
use loom_media::loom_media_close;

pub(super) struct File {
    path: Box<str>,
    parked: bool,
}

impl File {
    pub(super) fn new(path: &str) -> Box<Self> {
        Box::new(Self { path: path.into(), parked: false })
    }
}

impl Media {
    pub(super) fn hidden_bytes(&self) -> usize {
        if self.file.is_none() || self.idle == 0 || matches!(self.handle, 0 | hosted::HANDLE) || self.wanted.is_some() {
            return 0;
        }
        if self.frames == 1 && self.duration == 0. { pixmap_bytes(self.size.0, self.size.1) } else { 0 }
    }

    fn park(&mut self) {
        let Some(file) = &mut self.file else { return };
        file.parked = true;
        loom_media_close(self.handle);
        self.handle = 0;
        self.pixels = None;
        self.reduced = None;
        self.reducing = false;
    }

    pub(super) fn unpark(&mut self, generation: u64, id: u32) {
        let request = self.request(generation, id);
        let Some(file) = self.file.as_mut().filter(|file| file.parked) else { return };
        submit(Job::Open(request, OpenInput::Path(file.path.to_string())));
        file.parked = false;
        self.idle = 0;
    }
}

pub(super) fn park_oldest(items: &mut [Media], mut held: usize) {
    if held <= HIDDEN_PICTURE_BYTES {
        return;
    }
    let mut hidden: Vec<_> = items.iter_mut().filter(|media| media.hidden_bytes() > 0).collect();
    hidden.sort_by_key(|media| std::cmp::Reverse(media.idle));
    for media in hidden {
        if held <= HIDDEN_PICTURE_BYTES {
            break;
        }
        held -= media.hidden_bytes();
        media.park();
    }
}

#[cfg(test)]
mod tests {
    use super::super::{STORE, count, loom_image_height, loom_image_paint, loom_image_state, loom_image_width, open_path, reset, retire_idle, tests::{exclusive, wait_until}};
    use super::*;
    use crate::desktop::stage;

    fn paint(id: u32) -> bool {
        loom_image_paint(id, 0., 0., 0., 4., 4., 0., 0., 4., 4., 0., 0., 0., 0., 0, 1.)
    }

    fn end_frame() {
        STORE.with_borrow_mut(retire_idle);
        stage::reset();
    }

    fn pixels(id: u32) -> Option<Vec<u8>> {
        STORE.with_borrow(|s| Some(s.items[id as usize - 1].pixels.as_ref()?.bytes().to_vec()))
    }

    fn held() -> usize {
        STORE.with_borrow(|s| s.items.iter().filter_map(|media| media.pixels.as_ref()).map(|pixels| pixels.bytes().len()).sum())
    }

    #[test]
    #[cfg(feature = "capture")]
    fn pictures_scrolled_away_are_bounded_and_come_back_with_the_same_pixels() {
        const SIDE: u32 = 1024;
        let _guard = exclusive();
        reset();
        let folder = std::env::temp_dir().join(format!("loom-parked-{}", std::process::id()));
        std::fs::create_dir_all(&folder).unwrap();
        let each = pixmap_bytes(SIDE, SIDE);
        let total = HIDDEN_PICTURE_BYTES / each + 6;
        let ids: Vec<_> = (0..total).map(|index| {
            let path = folder.join(format!("{index}.png"));
            image::save_buffer(&path, &[index as u8, 90, 200, 255].repeat((SIDE * SIDE) as usize), SIDE, SIDE, image::ColorType::Rgba8).unwrap();
            let id = open_path(&path.to_string_lossy());
            wait_until(|| paint(id));
            end_frame();
            assert!(held() <= HIDDEN_PICTURE_BYTES + 2 * each, "after {index}");
            id
        }).collect();
        assert_eq!(count() as usize, total);
        let (first, last) = (ids[0], ids[total - 1]);
        assert!(pixels(first).is_none() && pixels(last).is_some());
        assert_eq!((loom_image_state(first), loom_image_width(first), loom_image_height(first)), (1, SIDE, SIDE));

        assert!(!paint(first));
        wait_until(|| paint(first));
        end_frame();
        assert_eq!(pixels(first).unwrap(), [200, 90, 0, 255].repeat((SIDE * SIDE) as usize));
        assert!(held() <= HIDDEN_PICTURE_BYTES + 2 * each);
        reset();
        stage::reset();
        let _ = std::fs::remove_dir_all(folder);
    }

    #[test]
    fn visible_and_hosted_pictures_are_never_parked() {
        let side = 4096;
        let picture = |handle, idle, path: Option<&str>| Media {
            handle,
            idle,
            frames: 1,
            size: (side, side),
            file: path.map(File::new),
            ..Media::default()
        };
        let mut items = vec![
            picture(u64::MAX - 1, 0, Some("visible")),
            picture(u64::MAX - 2, 9, Some("hidden")),
            picture(hosted::HANDLE, 9, None),
            picture(u64::MAX - 3, 9, None),
            Media { duration: 1., frames: 8, ..picture(u64::MAX - 4, 9, Some("moving")) },
            Media { wanted: Some(0), ..picture(u64::MAX - 5, 9, Some("decoding")) },
            picture(u64::MAX - 6, 3, Some("recent")),
        ];
        assert!(pixmap_bytes(side, side) == HIDDEN_PICTURE_BYTES);
        let held = items.iter().map(Media::hidden_bytes).sum();
        park_oldest(&mut items, held);
        let parked: Vec<_> = items.iter().map(|media| media.file.as_ref().is_some_and(|file| file.parked)).collect();
        assert_eq!(parked, [false, true, false, false, false, false, false]);
    }
}
