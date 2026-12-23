use super::super::stage::snapped;
use super::{Media, Pixmap, red_and_blue_swapped};
use gpui::{Bounds, Pixels, RenderImage, point, px};
use std::sync::Arc;

type Pixel = [u8; 4];
const CLEAR: Pixel = [0; 4];

#[derive(Default)]
pub(super) struct Cut {
    step: [u32; 2],
    pub(super) origin: Option<[u32; 2]>,
}

fn is_clear(pixels: &[Pixel]) -> bool {
    pixels.iter().fold(0, |all, pixel| all | u32::from_ne_bytes(*pixel)) == 0
}

fn ink(pixels: &[Pixel], width: usize) -> Option<[usize; 4]> {
    let rows = pixels.chunks_exact(width);
    let top = rows.clone().position(|row| !is_clear(row))?;
    let bottom = rows.clone().rposition(|row| !is_clear(row))? + 1;
    let middle = (top + bottom) / 2;
    let from_the_middle = rows.clone().take(bottom).skip(middle).chain(rows.take(middle).skip(top).rev());
    let (mut left, mut right) = (width, 0);
    for row in from_the_middle {
        if !is_clear(&row[..left]) {
            left = row.iter().position(|pixel| *pixel != CLEAR)?;
        }
        if !is_clear(&row[right..]) {
            right = row.iter().rposition(|pixel| *pixel != CLEAR)? + 1;
        }
    }
    Some([left, top, right, bottom])
}

fn divisor(a: u32, b: u32) -> u32 {
    if b == 0 { a } else { divisor(b, a % b) }
}

fn joined(step: u32, needed: u32) -> u32 {
    if step == 0 { needed } else { step / divisor(step, needed) * needed }
}

fn on_device(from: Pixels, length: Pixels, scale: f32) -> (f32, u32) {
    let start = snapped(from, scale);
    (start, (snapped(from + length, scale) - start).max(0.) as u32)
}

fn exactly(at: u32, side: u32, shown: u32) -> Option<f32> {
    let scaled = u64::from(at) * u64::from(shown);
    scaled.is_multiple_of(u64::from(side)).then(|| (scaled / u64::from(side)) as f32)
}

pub(super) fn cut([width, height]: [u32; 2], [across, down]: [u32; 2], rgba: &[u8]) -> Option<(Pixmap, [u32; 2])> {
    if across == 0 || down == 0 || across == width && down == height {
        return None;
    }
    let pixels = rgba.as_chunks().0;
    let [left, top, right, bottom] = ink(pixels, width as usize)?.map(|edge| edge as u32);
    let low = |edge: u32, step: u32| edge.saturating_sub(1) / step * step;
    let high = |edge: u32, step: u32, side: u32| ((edge + 1).div_ceil(step) * step).min(side);
    let (left, top) = (low(left, across), low(top, down));
    let (right, bottom) = (high(right, across, width), high(bottom, down, height));
    if (right - left, bottom - top) == (width, height) {
        return None;
    }
    let mut kept = Vec::with_capacity((right - left) as usize * (bottom - top) as usize);
    for row in pixels.chunks_exact(width as usize).take(bottom as usize).skip(top as usize) {
        kept.extend(row[left as usize..right as usize].iter().map(|&pixel| red_and_blue_swapped(pixel)));
    }
    Some((Pixmap::from_bgra(right - left, bottom - top, kept.into_flattened())?, [left, top]))
}

impl Media {
    pub(super) fn step(&self) -> [u32; 2] {
        if self.softens { [0; 2] } else { self.cut.step }
    }

    pub(super) fn resize(&mut self, width: u32, height: u32) {
        if self.size != (width, height) {
            self.size = (width, height);
            self.cut = Cut::default();
        }
    }

    pub(super) fn place(&mut self, image: Bounds<Pixels>, scale: f32) -> Option<Bounds<Pixels>> {
        let (width, height) = self.size;
        let (x, across) = on_device(image.origin.x, image.size.width, scale);
        let (y, down) = on_device(image.origin.y, image.size.height, scale);
        let divides = |side: u32, shown: u32| side > 0 && shown > 0 && side.is_multiple_of(shown);
        if !divides(width, across) || !divides(height, down) {
            self.cut.step = [width, height];
            return None;
        }
        self.cut.step = [joined(self.cut.step[0], width / across), joined(self.cut.step[1], height / down)];
        let ([left, top], pixels) = (self.cut.origin?, self.pixels.as_ref()?);
        let horizontal = |at: u32| Some(px((x + exactly(at, width, across)?) / scale));
        let vertical = |at: u32| Some(px((y + exactly(at, height, down)?) / scale));
        Some(Bounds::from_corners(
            point(horizontal(left)?, vertical(top)?),
            point(horizontal(left + pixels.width)?, vertical(top + pixels.height)?),
        ))
    }

    pub(super) fn keep_whole(&mut self, retired: &mut Vec<Arc<RenderImage>>) {
        self.cut.step = [self.size.0, self.size.1];
        self.restore(retired);
    }

    pub(super) fn restore(&mut self, retired: &mut Vec<Arc<RenderImage>>) {
        let (Some([left, top]), Some(kept)) = (self.cut.origin.take(), &self.pixels) else { return };
        let (width, height) = self.size;
        let mut whole = vec![CLEAR; width as usize * height as usize];
        let rows = whole.chunks_exact_mut(width as usize).skip(top as usize);
        for (row, part) in rows.zip(kept.bytes().as_chunks::<4>().0.chunks_exact(kept.width as usize)) {
            row[left as usize..][..part.len()].copy_from_slice(part);
        }
        self.pixels = Pixmap::from_bgra(width, height, whole.into_flattened());
        retired.extend(self.prepared.drain().map(|(_, image)| image));
    }
}

#[cfg(all(test, feature = "capture"))]
mod tests {
    use super::super::{STORE, hosted::*, loom_image_paint, open_path, reset, still::loom_image_read, tests::{exclusive, wait_until}};
    use super::*;
    use crate::desktop::stage::{self, Scene, rect};
    use gpui::{AppContext, Context, HeadlessAppContext, IntoElement, Render, Styled, Window, canvas, size};

    const SCALE: f32 = 2.;

    struct Shown(Scene);

    impl Render for Shown {
        fn render(&mut self, _: &mut Window, _: &mut Context<Self>) -> impl IntoElement {
            let scene = self.0.clone();
            canvas(|_, _, _| {}, move |_, _, window: &mut Window, _: &mut gpui::App| scene.paint(window)).size_full()
        }
    }

    fn blob(side: u32, center: [u32; 2], radius: u32) -> Vec<u8> {
        (0..side * side)
            .flat_map(|at| {
                let (x, y) = (at % side, at / side);
                let reach = x.abs_diff(center[0]).pow(2) + y.abs_diff(center[1]).pow(2);
                if reach <= radius * radius { [(x * 5 % 200) as u8, (y * 3 % 200) as u8, (reach % 180) as u8, 200] } else { CLEAR }
            })
            .collect()
    }

    fn push(id: u32, side: u32, rgba: &[u8]) {
        assert!(loom_image_push(id, side, side, Some(rgba.into())));
    }

    fn staged(id: u32, [x, y, w, h]: [f32; 4]) -> Scene {
        stage::begin(rect(0., 0., 200., 200.), SCALE);
        assert!(loom_image_paint(id, 0., x, y, w, h, x, y, w, h, 0., 0., 0., 0., 0, 1.));
        stage::end()
    }

    fn drawn(scene: Scene) -> Vec<u8> {
        let mut cx = HeadlessAppContext::with_platform(
            gpui_platform::current_text_system(),
            Arc::new(()),
            gpui_platform::current_headless_renderer,
        );
        let window = cx.open_window(size(px(200.), px(200.)), move |_, cx| cx.new(|_| Shown(scene))).unwrap();
        assert_eq!(cx.update_window(window.into(), |_, window, _| window.scale_factor()).unwrap(), SCALE);
        cx.run_until_parked();
        cx.capture_screenshot(window.into()).unwrap().into_bytes()
    }

    fn kept(id: u32) -> [u32; 2] {
        STORE.with_borrow(|s| s.items[id as usize - 1].pixels.as_ref().map(|pixels| [pixels.width, pixels.height]).unwrap())
    }

    #[test]
    fn a_moving_picture_keeps_only_its_ink_and_draws_the_same_pixels() {
        let _guard = exclusive();
        for (side, place) in [(152, [17., 9., 76., 76.]), (152, [119.4, -10.6, 76., 76.]), (152, [51.3, 33.8, 38., 38.]), (152, [90., 20., 19., 76.]), (64, [30., 40., 32., 16.])] {
            let pixels = blob(side, [side / 2 - 7, side / 2 + 5], side / 4);
            reset();
            let id = loom_image_create();
            push(id, side, &pixels);
            let whole = drawn(staged(id, place));
            assert_eq!(kept(id), [side; 2]);
            push(id, side, &pixels);
            let [width, height] = kept(id);
            assert!(width * height * 2 < side * side, "{width}x{height} of {side}");
            assert!(drawn(staged(id, place)) == whole, "{side} at {place:?}");
            assert_eq!(kept(id), [width, height]);
        }
        reset();
    }

    #[test]
    fn a_picture_that_is_not_reduced_by_a_whole_number_is_never_cut() {
        let _guard = exclusive();
        for place in [[0., 0., 80., 80.], [0., 0., 76., 80.], [0., 0., 152., 152.], [0., 0., 57., 57.]] {
            reset();
            let (id, pixels) = (loom_image_create(), blob(152, [60, 80], 30));
            for _ in 0..3 {
                push(id, 152, &pixels);
                assert_eq!(kept(id), [152; 2], "{place:?}");
                staged(id, place);
            }
        }
        reset();
    }

    #[test]
    fn a_place_that_cannot_show_the_part_exactly_gets_the_whole_picture_back() {
        let _guard = exclusive();
        reset();
        let (id, pixels) = (loom_image_create(), blob(152, [60, 80], 30));
        push(id, 152, &pixels);
        staged(id, [0., 0., 76., 76.]);
        push(id, 152, &pixels);
        assert_ne!(kept(id), [152; 2]);
        let other = drawn(staged(id, [0., 0., 83.5, 83.5]));
        assert_eq!(kept(id), [152; 2]);
        let fresh = loom_image_create();
        push(fresh, 152, &pixels);
        assert!(drawn(staged(fresh, [0., 0., 83.5, 83.5])) == other);
        push(id, 152, &pixels);
        assert_eq!(kept(id), [152; 2]);
        reset();
    }

    #[test]
    fn rounded_and_cropped_pictures_and_readers_get_every_pixel() {
        let _guard = exclusive();
        let pixels = blob(64, [30, 20], 12);
        let uses: [fn(u32); 3] = [
            |id| assert!(loom_image_paint(id, 0., 0., 0., 64., 64., 0., 0., 64., 64., 8., 8., 8., 8., 0, 1.)),
            |id| assert!(loom_image_paint(id, 0., 0., 0., 64., 32., 0., 0., 64., 64., 0., 0., 0., 0., 0, 1.)),
            |id| {
                let mut out = vec![0; 64 * 64 * 4];
                assert!(loom_image_read(id, out.as_mut_slice().into()));
                assert!(out == super::super::swap_red_blue(&blob(64, [30, 20], 12)));
            },
        ];
        for used in uses {
            reset();
            let id = loom_image_create();
            push(id, 64, &pixels);
            staged(id, [0., 0., 32., 32.]);
            push(id, 64, &pixels);
            assert_ne!(kept(id), [64; 2]);
            stage::begin(rect(0., 0., 200., 200.), SCALE);
            used(id);
            stage::end();
            assert_eq!(kept(id), [64; 2]);
            push(id, 64, &pixels);
            assert_eq!(kept(id), [64; 2]);
        }
        reset();
    }

    #[test]
    fn color_without_alpha_is_ink_and_an_empty_picture_stays_whole() {
        let mut pixels = vec![0; 16 * 16 * 4];
        assert!(cut([16; 2], [1; 2], &pixels).is_none());
        pixels[(5 * 16 + 9) * 4] = 1;
        let (part, origin) = cut([16; 2], [1; 2], &pixels).unwrap();
        assert_eq!((part.width, part.height, origin), (3, 3, [8, 4]));
        let (part, origin) = cut([16; 2], [4, 8], &pixels).unwrap();
        assert_eq!((part.width, part.height, origin), (4, 8, [8, 0]));
        for (at, bounds) in [([2, 1], [2, 1, 10, 6]), ([13, 11], [2, 1, 14, 12]), ([0, 15], [0, 1, 14, 16])] {
            pixels[(at[1] * 16 + at[0]) * 4 + 3] = 9;
            assert_eq!(ink(pixels.as_chunks().0, 16), Some(bounds));
        }
        assert!(cut([16; 2], [0; 2], &pixels).is_none());
        assert!(cut([16; 2], [16; 2], &pixels).is_none());
    }

    #[test]
    fn a_decoded_sticker_is_cut_by_its_worker() {
        let _guard = exclusive();
        reset();
        let id = open_path(concat!(env!("CARGO_MANIFEST_DIR"), "/../media/fixtures/plane.tgs"));
        let paint = |time: f64| {
            stage::begin(rect(0., 0., 200., 200.), SCALE);
            loom_image_paint(id, time, 0., 0., 128., 128., 0., 0., 128., 128., 0., 0., 0., 0., 0, 1.)
        };
        wait_until(|| paint(0.));
        let whole = STORE.with_borrow(|s| s.items[id as usize - 1].size);
        wait_until(|| {
            paint(0.5);
            kept(id) != [whole.0, whole.1]
        });
        assert!(STORE.with_borrow(|s| s.items[id as usize - 1].cut.origin).is_some());
        reset();
    }
}
