use super::{Job, Media, Pixmap, Store, deltas::Deltas, submit};
use gpui::RenderImage;
use std::sync::{Arc, Weak};

pub(super) const IDLE_SWEEPS: u32 = 2;
const MIN_BYTES: usize = 16 * 1024;

#[derive(Default)]
pub(super) enum Packing {
    #[default]
    Untried,
    Queued,
    Refused,
    Packed(Packed),
}

pub(super) struct Packed {
    width: u32,
    height: u32,
    deltas: Deltas,
}

impl Packed {
    fn pixels(&self) -> Option<Pixmap> {
        let pixels = self.deltas.pixels(self.width as usize, self.width as usize * self.height as usize)?;
        Pixmap::from_bgra(self.width, self.height, pixels)
    }
}

pub(super) fn packed(image: &RenderImage) -> Option<Packed> {
    let (pixels, size) = (image.as_bytes(0)?, image.size(0));
    let deltas = Deltas::new(pixels.as_chunks().0, size.width.0 as usize, pixels.len() / 8 * 7)?;
    Some(Packed { width: size.width.0 as u32, height: size.height.0 as u32, deltas })
}

impl Media {
    pub(super) fn show(&mut self, pixels: Option<Pixmap>) {
        self.pixels = pixels;
        self.packing = Packing::Untried;
    }

    pub(super) fn has_pixels(&self) -> bool {
        self.pixels.is_some() || matches!(self.packing, Packing::Packed(_))
    }

    pub(super) fn unpack(&mut self) {
        if self.pixels.is_none()
            && let Packing::Packed(packed) = &self.packing
        {
            self.pixels = packed.pixels();
        }
    }

    pub(super) fn finish_packing(&mut self, source: &Weak<RenderImage>, packed: Option<Packed>) {
        if matches!(self.packing, Packing::Queued) && self.pixels.as_ref().is_some_and(|pixels| Weak::ptr_eq(source, &Arc::downgrade(&pixels.image))) {
            self.packing = packed.map_or(Packing::Refused, Packing::Packed);
        }
    }

    #[cfg(test)]
    pub(super) fn packed_bytes(&self) -> usize {
        if let Packing::Packed(packed) = &self.packing { packed.deltas.bytes() } else { 0 }
    }
}

pub(super) fn pack_idle(store: &mut Store) {
    for (index, media) in store.items.iter_mut().enumerate() {
        if media.idle < IDLE_SWEEPS || media.reducing {
            continue;
        }
        match media.packing {
            Packing::Packed(_) => media.pixels = None,
            Packing::Untried => {
                let Some(pixels) = &media.pixels else { continue };
                if pixels.bytes().len() >= MIN_BYTES {
                    media.packing = Packing::Queued;
                    let source = Arc::downgrade(&pixels.image);
                    submit(Job::Pack(media.request(store.generation, index as u32), source));
                }
            }
            Packing::Queued | Packing::Refused => {}
        }
    }
}

#[cfg(test)]
mod tests {
    use super::super::{POOL, cpu_bytes, loom_image_paint, loom_image_state, reset, retire_idle, still::loom_image_read, tests::{exclusive, wait_until}};
    use super::super::hosted::{loom_image_create, loom_image_push};
    use super::*;
    use crate::desktop::{media::STORE, stage};

    const SIDE: u32 = 128;
    const RAW: usize = (SIDE * SIDE * 4) as usize;

    fn stripes(shift: u32) -> Vec<u8> {
        (0..SIDE * SIDE).flat_map(|i| [(i / SIDE / 16 + shift) as u8, (i % SIDE / 8) as u8, shift as u8, 255]).collect()
    }

    fn noise() -> Vec<u8> {
        let mut seed = 1_u32;
        (0..RAW).map(|_| { seed = seed.wrapping_mul(1_664_525).wrapping_add(1_013_904_223); (seed >> 24) as u8 }).collect()
    }

    fn sweep(count: u32) {
        for _ in 0..count {
            STORE.with_borrow_mut(retire_idle);
        }
    }

    fn settled() -> bool {
        POOL.done.lock().is_ok_and(|state| state.0 == 0 && state.1.is_empty())
    }

    fn paint(id: u32) -> bool {
        loom_image_paint(id, 0., 0., 0., 64., 64., 0., 0., 64., 64., 0., 0., 0., 0., 0, 1.)
    }

    fn shown(id: u32) -> Vec<u8> {
        STORE.with_borrow(|s| s.items[id as usize - 1].pixels.as_ref().map(|pixels| pixels.bytes().to_vec())).unwrap_or_default()
    }

    fn pushed(rgba: &[u8]) -> u32 {
        let id = loom_image_create();
        assert!(loom_image_push(id, SIDE, SIDE, Some(rgba.into())));
        id
    }

    #[test]
    fn pictures_that_left_the_screen_are_packed_and_come_back_unchanged() {
        let _guard = exclusive();
        reset();
        let ids: Vec<_> = (0..20).map(|shift| pushed(&stripes(shift))).collect();
        assert!(ids.iter().all(|&id| paint(id)));
        let before: Vec<_> = ids.iter().map(|&id| shown(id)).collect();
        sweep(IDLE_SWEEPS);
        assert_eq!(cpu_bytes(), 20 * RAW);
        sweep(1);
        wait_until(settled);
        sweep(1);
        assert!(cpu_bytes() < 20 * RAW / 3, "{} bytes are left", cpu_bytes());
        assert!(ids.iter().all(|&id| loom_image_state(id) == 1));
        assert!(paint(ids[3]));
        assert_eq!(shown(ids[3]), before[3]);
        let mut read = vec![0; RAW];
        assert!(loom_image_read(ids[7], read.as_mut_slice().into()));
        assert_eq!(read, before[7]);
        reset();
        stage::reset();
    }

    #[test]
    fn a_picture_that_comes_back_is_packed_once() {
        let _guard = exclusive();
        reset();
        let id = pushed(&stripes(5));
        for round in 0..3 {
            assert!(paint(id));
            sweep(IDLE_SWEEPS + 1);
            assert_eq!(settled(), round > 0);
            wait_until(settled);
            sweep(1);
            assert!(cpu_bytes() < RAW / 3);
        }
        assert!(loom_image_push(id, SIDE, SIDE, Some(stripes(9)[..].into())));
        assert_eq!(cpu_bytes(), RAW);
        assert!(paint(id));
        assert_eq!(shown(id)[..4], [9, 0, 9, 255]);
        reset();
        stage::reset();
    }

    #[test]
    fn small_and_noisy_pictures_stay_as_they_are() {
        let _guard = exclusive();
        reset();
        let noisy = pushed(&noise());
        let small = loom_image_create();
        assert!(loom_image_push(small, 8, 8, Some([7; 256][..].into())));
        sweep(IDLE_SWEEPS + 1);
        wait_until(settled);
        sweep(3);
        assert!(settled());
        assert_eq!(cpu_bytes(), RAW + 256);
        assert!(paint(noisy) && paint(small));
        reset();
        stage::reset();
    }

    #[test]
    fn a_picture_keeps_its_pixels_until_its_reduction_arrives() {
        let _guard = exclusive();
        reset();
        let id = pushed(&stripes(4));
        sweep(IDLE_SWEEPS + 1);
        wait_until(settled);
        STORE.with_borrow_mut(|s| s.items[id as usize - 1].reducing = true);
        sweep(3);
        assert!(cpu_bytes() > RAW);
        STORE.with_borrow_mut(|s| s.items[id as usize - 1].reducing = false);
        sweep(1);
        assert!(cpu_bytes() < RAW / 3);
        reset();
    }

    #[test]
    fn a_picture_replaced_while_it_is_packed_keeps_its_new_pixels() {
        let _guard = exclusive();
        reset();
        let id = pushed(&stripes(1));
        sweep(IDLE_SWEEPS + 1);
        assert!(loom_image_push(id, SIDE, SIDE, Some(stripes(2)[..].into())));
        wait_until(settled);
        assert!(paint(id));
        assert_eq!(shown(id)[..4], [2, 0, 2, 255]);
        reset();
        stage::reset();
    }
}
