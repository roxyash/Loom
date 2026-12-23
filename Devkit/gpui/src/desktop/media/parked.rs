use super::{Job, Media, OpenInput, hosted, submit};
use crate::budget::{HIDDEN_ANIMATION_BYTES, HIDDEN_PICTURE_BYTES, pixmap_bytes};
use loom_media::{loom_media_close, loom_media_frame_bytes, loom_media_frame_start};

#[derive(Default)]
pub(super) struct File {
    path: Box<str>,
    parked: bool,
    frame_bytes: usize,
    pub(super) starts: Vec<f64>,
}

impl File {
    pub(super) fn new(path: &str) -> Box<Self> {
        Box::new(Self { path: path.into(), ..Self::default() })
    }

    pub(super) fn opened(&mut self, handle: u64) {
        self.frame_bytes = loom_media_frame_bytes(handle);
    }
}

#[derive(Clone, Copy, Default, Debug, PartialEq)]
pub(super) struct Hidden {
    stills: usize,
    animations: usize,
}

impl std::ops::AddAssign for Hidden {
    fn add_assign(&mut self, other: Self) {
        self.stills += other.stills;
        self.animations += other.animations;
    }
}

impl Media {
    pub(super) fn hidden(&self) -> Hidden {
        let none = Hidden::default();
        let Some(file) = &self.file else { return none };
        if self.idle == 0 || matches!(self.handle, 0 | hosted::HANDLE) || self.wanted.is_some() {
            return none;
        }
        let picture = pixmap_bytes(self.size.0, self.size.1);
        if file.frame_bytes > 0 {
            Hidden { animations: file.frame_bytes + picture, ..none }
        } else if self.frames == 1 && self.duration == 0. {
            Hidden { stills: picture, ..none }
        } else {
            none
        }
    }

    fn park(&mut self) {
        let (handle, frames) = (self.handle, self.frames);
        let Some(file) = &mut self.file else { return };
        if file.frame_bytes > 0 && file.starts.is_empty() {
            file.starts = (0..frames).map(|index| loom_media_frame_start(handle, index)).collect();
        }
        file.parked = true;
        loom_media_close(handle);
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

pub(super) fn park_hidden(items: &mut [Media], held: Hidden) {
    park_oldest(items, held.stills, HIDDEN_PICTURE_BYTES, |hidden| hidden.stills);
    park_oldest(items, held.animations, HIDDEN_ANIMATION_BYTES, |hidden| hidden.animations);
}

fn park_oldest(items: &mut [Media], mut held: usize, limit: usize, bytes: fn(Hidden) -> usize) {
    if held <= limit {
        return;
    }
    let mut hidden: Vec<_> = items.iter_mut().filter(|media| bytes(media.hidden()) > 0).collect();
    hidden.sort_by_key(|media| std::cmp::Reverse(media.idle));
    for media in hidden {
        if held <= limit {
            break;
        }
        held -= bytes(media.hidden());
        media.park();
    }
}

#[cfg(test)]
mod tests {
    use super::super::{STORE, count, loom_image_duration, loom_image_frame_count, loom_image_frame_start, loom_image_height, loom_image_paint, loom_image_state, loom_image_width, open_path, playback_tick, reset, retire_idle, tests::{exclusive, wait_until}};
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
    #[cfg(feature = "capture")]
    fn animations_scrolled_away_are_bounded_and_keep_their_timeline() {
        const SIDE: u32 = 512;
        let _guard = exclusive();
        reset();
        let folder = std::env::temp_dir().join(format!("loom-parked-gif-{}", std::process::id()));
        std::fs::create_dir_all(&folder).unwrap();
        let path = folder.join("first.gif");
        let colors = [[200, 90, 10, 255], [10, 90, 200, 255], [90, 200, 10, 255]];
        let mut file = image::codecs::gif::GifEncoder::new(std::fs::File::create(&path).unwrap());
        for color in colors {
            let frame = image::RgbaImage::from_pixel(SIDE, SIDE, image::Rgba(color));
            file.encode_frame(image::Frame::from_parts(frame, 0, 0, image::Delay::from_numer_denom_ms(120, 1))).unwrap();
        }
        drop(file);
        let id = open_path(&path.to_string_lossy());
        let show = |time| loom_image_paint(id, time, 0., 0., 4., 4., 0., 0., 4., 4., 0., 0., 0., 0., 0, 1.);
        let settle = |time| {
            wait_until(|| {
                show(time);
                STORE.with_borrow(|s| s.items[0].pixels.is_some() && s.items[0].wanted.is_none() && s.items[0].shows(playback_tick(time, 0.36)))
            });
            let shown = pixels(id).unwrap();
            end_frame();
            shown
        };
        let before = [0., 0.14, 0.26].map(settle);
        assert!(before[0] != before[1] && before[1] != before[2]);
        let timeline = || (0..3).map(|index| loom_image_frame_start(id, index)).collect::<Vec<_>>();
        assert_eq!(timeline(), [0., 0.12, 0.24]);

        STORE.with_borrow_mut(|s| {
            assert!(s.items[0].file.as_ref().is_some_and(|file| file.frame_bytes > 0));
            s.items.push(Media {
                handle: u64::MAX - 1,
                frames: 2,
                duration: 1.,
                file: Some(Box::new(File { frame_bytes: HIDDEN_ANIMATION_BYTES, ..File::default() })),
                ..Media::default()
            });
        });
        end_frame();
        STORE.with_borrow(|s| assert_eq!([0, 1].map(|index| s.items[index].file.as_ref().map(|file| file.parked)), [Some(true), Some(false)]));
        assert_eq!((loom_image_state(id), loom_image_frame_count(id), loom_image_duration(id)), (1, 3, 0.36));
        assert_eq!(timeline(), [0., 0.12, 0.24]);
        assert_eq!([0., 0.14, 0.26].map(settle), before);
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
        let mut held = Hidden::default();
        items.iter().for_each(|media| held += media.hidden());
        park_hidden(&mut items, held);
        let parked: Vec<_> = items.iter().map(|media| media.file.as_ref().is_some_and(|file| file.parked)).collect();
        assert_eq!(parked, [false, true, false, false, false, false, false]);
    }
}
