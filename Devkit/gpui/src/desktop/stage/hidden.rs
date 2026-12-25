use super::{Fill, Item, Shape, keep_thin, snapped};
use crate::desktop::{blur::REACH, media};
use gpui::{Bounds, CornerCurve, Corners, Edges, Hsla, Pixels, Window, point, px};
use std::cell::Cell;

const ARC_INSET: f32 = 0.3;

type Area = [f32; 4];

thread_local! {
    static ON_THE_PROCESSOR: Cell<Option<bool>> = const { Cell::new(None) };
}

pub(super) fn draws_on_the_processor(window: &Window) -> bool {
    ON_THE_PROCESSOR.get().unwrap_or_else(|| {
        let is_so = window.gpu_specs().is_none_or(|specs| specs.is_software_emulated);
        ON_THE_PROCESSOR.set(Some(is_so));
        is_so
    })
}

const CELL: f32 = 8.;
const CELLS: usize = 256;
const WORDS: usize = CELLS / 64;
const LEAST_HIDDEN: usize = 128;

pub(super) struct Open {
    rows: Vec<[u64; WORDS]>,
    area: Area,
    columns: usize,
    pub(super) color: Hsla,
}

impl Open {
    pub(super) fn under(items: &[Item], scale: f32) -> Option<Self> {
        let (back, rest) = items.split_first()?;
        let Shape::Quad(bounds, radii, Fill::Solid(color), edges, _) = &back.shape else { return None };
        let area = on_device(bounds.intersect(&back.clip), scale);
        let [columns, rows] = [area[2] - area[0], area[3] - area[1]].map(|length| (length / CELL).ceil().max(0.) as usize);
        if color.a < 1. || *radii != Corners::default() || *edges != Edges::default() || columns > CELLS || rows > CELLS {
            return None;
        }
        if !rest.iter().any(|item| matches!(item.shape, Shape::Image(_))) {
            return None;
        }
        let mut open = Self { rows: vec![[0; WORDS]; rows], area, columns, color: *color };
        let mut hidden = 0;
        for item in rest {
            match &item.shape {
                Shape::Image(draw) if draw.opacity >= 1. && draw.radii == Corners::default() && media::is_opaque(&draw.data) => {
                    hidden += open.close(on_device(draw.bounds.intersect(&draw.image).intersect(&item.clip), scale));
                }
                Shape::Group(..) | Shape::Backdrop(_) | Shape::Glass(_) | Shape::Blend(..) => return None,
                _ => {}
            }
        }
        (hidden >= LEAST_HIDDEN).then_some(open)
    }

    pub(super) fn place(&self, scale: f32) -> Bounds<Pixels> {
        let [left, top, right, bottom] = self.area.map(|edge| px(edge / scale));
        Bounds::from_corners(point(left, top), point(right, bottom))
    }

    fn close(&mut self, photo: Area) -> usize {
        let cells = |from: f32, to: f32, start: f32, end: f32, count: usize| {
            let first = ((from - start) / CELL).ceil().max(0.) as usize;
            let last = if to >= end { count } else { ((to - start) / CELL).floor().max(0.) as usize };
            first..last.max(first)
        };
        let across = cells(photo[0], photo[2], self.area[0], self.area[2], self.columns);
        let down = cells(photo[1], photo[3], self.area[1], self.area[3], self.rows.len());
        let count = across.len() * down.len();
        if count > 0 {
            let rows = &mut self.rows[down];
            for word in across.start / 64..=(across.end - 1) / 64 {
                let mask = below(across.end, word) & !below(across.start, word);
                rows.iter_mut().for_each(|row| row[word] |= mask);
            }
        }
        count
    }

    pub(super) fn rectangles(&self, scale: f32, mut found: impl FnMut(Bounds<Pixels>)) {
        let (mut open, mut runs, mut last) = (Vec::<(usize, usize, usize)>::with_capacity(32), Vec::with_capacity(32), [u64::MAX; WORDS]);
        let whole: [u64; WORDS] = std::array::from_fn(|word| below(self.columns, word));
        let edge = |cell: usize, start: f32, end: f32| px((start + cell as f32 * CELL).min(end) / scale);
        for (at, row) in self.rows.iter().chain([&[u64::MAX; WORDS]]).enumerate() {
            if *row == last {
                continue;
            }
            last = *row;
            let mut left: [u64; WORDS] = std::array::from_fn(|word| !row[word] & whole[word]);
            runs.clear();
            while let Some(run) = first_run(&left) {
                left.iter_mut().enumerate().for_each(|(word, left)| *left &= !below(run.1, word));
                let since = open.iter().find(|(from, to, _)| (*from, *to) == run).map_or(at, |(_, _, since)| *since);
                runs.push((run.0, run.1, since));
            }
            for &(from, to, since) in open.iter().filter(|run| !runs.contains(run)) {
                let (left, right) = (edge(from, self.area[0], self.area[2]), edge(to, self.area[0], self.area[2]));
                found(Bounds::from_corners(point(left, edge(since, self.area[1], self.area[3])), point(right, edge(at, self.area[1], self.area[3]))));
            }
            std::mem::swap(&mut open, &mut runs);
        }
    }
}

fn below(end: usize, word: usize) -> u64 {
    match end.saturating_sub(word * 64) {
        0 => 0,
        bits @ 1..64 => (1 << bits) - 1,
        _ => u64::MAX,
    }
}

fn first_run(cells: &[u64; WORDS]) -> Option<(usize, usize)> {
    let find = |from: usize, flip: u64| {
        (from / 64..WORDS).find_map(|word| {
            let bits = (cells[word] ^ flip) & if word == from / 64 { u64::MAX << (from % 64) } else { u64::MAX };
            (bits != 0).then(|| word * 64 + bits.trailing_zeros() as usize)
        })
    };
    let from = find(0, 0)?;
    Some((from, find(from, u64::MAX).unwrap_or(CELLS)))
}

fn on_device(area: Bounds<Pixels>, scale: f32) -> Area {
    [area.left(), area.top(), area.right(), area.bottom()].map(|edge| snapped(edge, scale))
}

impl Item {
    pub(super) fn hidden_by(&self, next: &Item, scale: f32) -> Option<Bounds<Pixels>> {
        let Shape::Shadow(casts, _, shadow) = &self.shape else { return self.is_under(next, scale).then_some(self.clip) };
        if shadow.inset {
            return None;
        }
        let (bounds, radii, border) = match &next.shape {
            Shape::Quad(bounds, radii, Fill::Solid(color), edges, _) if color.a >= 1. => {
                let Edges { top, right, bottom, left } = *edges;
                (*bounds, *radii, top.max(right).max(bottom).max(left))
            }
            Shape::Image(draw) if draw.opacity >= 1. && media::is_opaque(&draw.data) => {
                (draw.bounds.intersect(&draw.image), draw.radii, Pixels::ZERO)
            }
            _ => return None,
        };
        let clip = next.clip.intersect(&self.clip);
        let hidden = inside_exact(&bounds.dilate(-border), &radii, next.curve, &clip, scale, border == Pixels::ZERO)?;
        let drawn = (*casts + shadow.offset).dilate(shadow.spread_radius + shadow.blur_radius * REACH).intersect(&self.clip);
        (area(hidden) * 2. >= area(drawn)).then_some(hidden)
    }

    fn is_under(&self, next: &Item, scale: f32) -> bool {
        let (Shape::Quad(bounds, ..), Shape::Image(draw)) = (&self.shape, &next.shape) else { return false };
        let pixels = |area: Bounds<Pixels>| [area.left(), area.top(), area.right(), area.bottom()].map(|edge| snapped(edge, scale));
        let [left, top, right, bottom] = pixels(keep_thin(*bounds, scale));
        let spans = |area: Bounds<Pixels>| {
            let [from_x, from_y, to_x, to_y] = pixels(area);
            from_x <= left && from_y <= top && to_x >= right && to_y >= bottom
        };
        self.clip == next.clip && !next.is_outside() && draw.opacity >= 1. && draw.radii == Corners::default()
            && spans(draw.bounds) && spans(draw.image) && media::is_opaque(&draw.data)
    }
}

pub(super) fn inside(bounds: &Bounds<Pixels>, radii: &Corners<Pixels>, curve: CornerCurve, clip: &Bounds<Pixels>, scale: f32) -> Option<Bounds<Pixels>> {
    inside_exact(bounds, radii, curve, clip, scale, false)
}

pub(super) fn inside_exact(bounds: &Bounds<Pixels>, radii: &Corners<Pixels>, curve: CornerCurve, clip: &Bounds<Pixels>, scale: f32, exact_edges: bool) -> Option<Bounds<Pixels>> {
    let radius = radii.top_left.max(radii.top_right).max(radii.bottom_right).max(radii.bottom_left);
    let corner = if curve == CornerCurve::Circular { radius * ARC_INSET } else { radius };
    let pad = px(1. / scale);
    let near = |at: Pixels| px((f32::from(at) * scale).ceil() / scale);
    let far = |at: Pixels| px((f32::from(at) * scale).floor() / scale);
    let (left, top, right, bottom) = if exact_edges && radius <= Pixels::ZERO {
        let whole = |at: Pixels| {
            let p = f32::from(at) * scale;
            (p - p.round()).abs() < 1e-4
        };
        let l = if bounds.left() <= clip.left() && (bounds.left() <= clip.left() - pad || whole(bounds.left())) { clip.left() } else { (bounds.left() + pad).max(clip.left()) };
        let t = if bounds.top() <= clip.top() && (bounds.top() <= clip.top() - pad || whole(bounds.top())) { clip.top() } else { (bounds.top() + pad).max(clip.top()) };
        let r = if bounds.right() >= clip.right() && (bounds.right() >= clip.right() + pad || whole(bounds.right())) { clip.right() } else { (bounds.right() - pad).min(clip.right()) };
        let b = if bounds.bottom() >= clip.bottom() && (bounds.bottom() >= clip.bottom() + pad || whole(bounds.bottom())) { clip.bottom() } else { (bounds.bottom() - pad).min(clip.bottom()) };
        (near(l), near(t), far(r), far(b))
    } else {
        let inner = bounds.dilate(-(corner + pad)).intersect(clip);
        (near(inner.left()), near(inner.top()), far(inner.right()), far(inner.bottom()))
    };
    (right > left && bottom > top).then(|| Bounds::from_corners(point(left, top), point(right, bottom)))
}

fn area(bounds: Bounds<Pixels>) -> f32 {
    f32::from(bounds.size.width) * f32::from(bounds.size.height)
}

pub(super) fn around(whole: Bounds<Pixels>, hidden: Bounds<Pixels>) -> impl Iterator<Item = Bounds<Pixels>> {
    let (left, top, right, bottom) = (whole.left(), whole.top(), whole.right(), whole.bottom());
    let strips = [
        (left, top, right, hidden.top()),
        (left, hidden.top(), hidden.left(), hidden.bottom()),
        (hidden.right(), hidden.top(), right, hidden.bottom()),
        (left, hidden.bottom(), right, bottom),
    ];
    strips.into_iter().filter(|(left, top, right, bottom)| right > left && bottom > top).map(|(a, b, c, d)| Bounds::from_corners(point(a, b), point(c, d)))
}

#[cfg(all(test, feature = "capture"))]
mod tests {
    use super::*;
    use super::super::{STAGE, Scene, begin, end, loom_clip_pop, loom_clip_push, loom_gradient, loom_gradient_stop, loom_quad, loom_shadow, loom_smooth_corners, rect, reset, rgba};
    use crate::desktop::media::tests::exclusive;
    use gpui::{AppContext, AtlasKey, AtlasTextureId, AtlasTile, BgraImage, Context, DevicePixels, ImageFrame, IntoElement, PlatformAtlas, PlatformHeadlessRenderer, Render, RenderImage, Size, Styled, TestAppContext, Window, canvas, size};
    use gpui_renderer_cpu::{Canvas, CpuRenderer};
    use std::{borrow::Cow, cell::{Cell, RefCell}, rc::Rc, sync::Arc, time::Duration};

    const SCALES: [f32; 6] = [1., 1.1, 1.25, 1.5, 1.75, 2.];
    const WIDE: f32 = 180.;
    const HIGH: f32 = 150.;
    const SIDES: (f32, f32) = (140., 110.);

    #[derive(Clone, Copy)]
    struct Card {
        at: (f32, f32),
        radius: f32,
        smooth: bool,
        border: f32,
        color: u32,
        gradient: &'static [u32],
        clip: Option<[f32; 4]>,
        inset: bool,
        blur: f32,
    }

    const CARD: Card = Card { at: (20., 16.), radius: 12., smooth: false, border: 0., color: 0x3390ecff, gradient: &[], clip: None, inset: false, blur: 2. };

    struct Shown(Scene);

    impl Render for Shown {
        fn render(&mut self, _: &mut Window, _: &mut Context<Self>) -> impl IntoElement {
            let scene = self.0.clone();
            canvas(|_, _, _| {}, move |_, _, window: &mut Window, cx: &mut gpui::App| scene.paint(window, cx)).size_full()
        }
    }

    fn record(card: Card, scale: f32, apart: bool) {
        reset();
        begin(rect(0., 0., WIDE, HIGH), scale);
        loom_quad(0., 0., WIDE, HIGH, 0., 0., 0., 0., 0xe8e2d0ff, 0., 0);
        let ((x, y), (w, h), r) = (card.at, SIDES, card.radius);
        loom_smooth_corners(card.smooth);
        loom_shadow(x, y, w, h, r, r, r, r, 1., 3., card.blur, 0., card.inset, 0x000000a0);
        if apart {
            loom_quad(0., 0., 1., 1., 0., 0., 0., 0., 0, 0., 0);
            STAGE.with_borrow(|s| assert_eq!(s.frame.items.len(), 3));
        }
        if let Some([x, y, w, h]) = card.clip {
            loom_clip_push(x, y, w, h);
        }
        if !card.gradient.is_empty() {
            loom_gradient(60.);
        }
        for (i, color) in card.gradient.iter().enumerate() {
            loom_gradient_stop(i as f32 / (card.gradient.len() - 1) as f32, *color);
        }
        loom_smooth_corners(card.smooth);
        loom_quad(x, y, w, h, r, r, r, r, card.color, card.border, 0xff000080);
        if card.clip.is_some() {
            loom_clip_pop();
        }
    }

    fn picture(card: Card, scale: f32, apart: bool) -> Vec<u8> {
        record(card, scale, apart);
        drawn(end(), scale)
    }

    fn drawn(scene: Scene, scale: f32) -> Vec<u8> {
        let mut cx = TestAppContext::builder().with_text_system(gpui_platform::current_text_system()).with_renderer_factory(gpui_platform::current_headless_renderer).build();
        let window = cx.open_headless_window(size(px(WIDE), px(HIGH)), |_, cx| cx.new(|_| Shown(scene))).unwrap();
        cx.platform().window(window.into()).unwrap().simulate_scale_factor_change(scale);
        cx.update_window(window.into(), |_, window, cx| {
            assert_eq!(window.scale_factor(), scale);
            window.draw(cx).clear(cx);
        }).unwrap();
        cx.capture_screenshot(window.into()).unwrap().into_bytes()
    }

    fn hidden(card: Card, scale: f32) -> Option<Bounds<Pixels>> {
        record(card, scale, false);
        STAGE.with_borrow(|s| {
            let [_, shadow, quad] = s.frame.items.as_slice() else { panic!("{}", s.frame.items.len()) };
            shadow.hidden_by(quad, scale)
        })
    }

    #[test]
    fn a_shadow_without_its_hidden_part_looks_the_same() {
        let _guard = exclusive();
        let cards = [
            CARD,
            Card { at: (20.3, 16.7), ..CARD },
            Card { radius: 0., ..CARD },
            Card { radius: 24., at: (19.6, 15.45), ..CARD },
            Card { smooth: true, radius: 10., ..CARD },
            Card { blur: 0., ..CARD },
            Card { blur: 14., ..CARD },
            Card { border: 2., ..CARD },
            Card { gradient: &[0x3390ecff, 0xec5533ff], ..CARD },
            Card { clip: Some([24.4, 20.6, 122.2, 97.3]), ..CARD },
            Card { color: 0x3390ec80, ..CARD },
            Card { color: 0, ..CARD },
            Card { gradient: &[0x3390ecff, 0xec553300, 0xec5533ff], ..CARD },
            Card { inset: true, color: 0x3390ec80, ..CARD },
        ];
        for (i, card) in cards.into_iter().enumerate() {
            for scale in SCALES {
                let (whole, cut) = (picture(card, scale, true), picture(card, scale, false));
                let different = whole.chunks(4).zip(cut.chunks(4)).filter(|(a, b)| a != b).count();
                assert_eq!((whole.len(), different), (cut.len(), 0), "card {i} at {scale}");
            }
        }
        assert_ne!(picture(CARD, 1., false), picture(Card { inset: true, ..CARD }, 1., false));
        reset();
    }

    #[test]
    fn only_a_solid_view_right_after_a_shadow_hides_it() {
        let _guard = exclusive();
        for scale in SCALES {
            let whole = hidden(CARD, scale).unwrap();
            assert!(whole.left() > px(20.) && whole.right() < px(160.) && whole.top() > px(16.) && whole.bottom() < px(126.));
            assert!(whole.size.width > px(129.) && whole.size.height > px(99.), "{whole:?}");
            for card in [Card { smooth: true, radius: 8., ..CARD }, Card { border: 2., ..CARD }, Card { radius: 20., ..CARD }, Card { clip: Some([30., 24., 120., 95.]), ..CARD }] {
                let less = hidden(card, scale).unwrap();
                assert!(less.size.width < whole.size.width && less.size.height < whole.size.height);
            }
            for card in [
                Card { color: 0x3390ecfe, ..CARD },
                Card { gradient: &[0x3390ecff, 0xec5533ff], ..CARD },
                Card { inset: true, ..CARD },
                Card { clip: Some([20., 16., 140., 1.]), ..CARD },
                Card { clip: Some([20., 16., 60., 60.]), ..CARD },
                Card { blur: 14., ..CARD },
            ] {
                assert_eq!(hidden(card, scale), None);
            }
        }
        reset();
    }

    #[test]
    fn strips_around_a_hidden_part_meet_without_overlap() {
        let _guard = exclusive();
        for scale in SCALES {
            for step in 0..40 {
                let card = Card { at: (17. + step as f32 * 0.37, 14. + step as f32 * 0.23), ..CARD };
                let (whole, hidden) = (rect(0., 0., WIDE, HIGH), hidden(card, scale).unwrap());
                let pixels = |b: Bounds<Pixels>| {
                    let [a, c] = [b.left(), b.right()].map(|v| (f32::from(v) * scale).round() as i32);
                    let [b, d] = [b.top(), b.bottom()].map(|v| (f32::from(v) * scale).round() as i32);
                    (a, b, c, d)
                };
                for edge in [hidden.left(), hidden.top(), hidden.right(), hidden.bottom()] {
                    let device = f32::from(edge) * scale;
                    assert!((device - device.round()).abs() < 0.001, "{device}");
                }
                let mut seen = vec![0; (WIDE * scale * HIGH * scale * 1.2) as usize];
                let wide = (WIDE * scale).round() as i32;
                for (a, b, c, d) in around(whole, hidden).chain([hidden]).map(pixels) {
                    (b..d).flat_map(|y| (a..c).map(move |x| (y * wide + x) as usize)).for_each(|at| seen[at] += 1);
                }
                let count = (wide * (HIGH * scale).round() as i32) as usize;
                assert!(seen[..count].iter().all(|times| *times == 1), "{scale} {step}");
            }
        }
        let whole = rect(10., 10., 20., 20.);
        assert_eq!(around(whole, whole).count(), 0);
        reset();
    }

    #[test]
    fn an_opaque_image_right_after_a_shadow_hides_it_without_visual_change() {
        let _guard = exclusive();
        let opaque_bytes = vec![255u8; 40 * 40 * 4];
        let opaque = Arc::new(RenderImage::from_frames([ImageFrame {
            image: BgraImage::from_premultiplied_bgra(40, 40, opaque_bytes).unwrap(),
            delay: Duration::ZERO,
        }]));
        let mut clear_bytes = vec![255u8; 40 * 40 * 4];
        clear_bytes[3] = 128;
        let translucent = Arc::new(RenderImage::from_frames([ImageFrame {
            image: BgraImage::from_premultiplied_bgra(40, 40, clear_bytes).unwrap(),
            delay: Duration::ZERO,
        }]));
        assert!(media::is_opaque(&opaque));
        assert!(!media::is_opaque(&translucent));

        reset();
        begin(rect(0., 0., WIDE, HIGH), 1.);
        loom_shadow(0., 0., WIDE, HIGH, 0., 0., 0., 0., -4., 0., 18., 0., false, 0x00000040);
        super::super::image(media::Draw::whole(rect(0., 0., WIDE, HIGH), Arc::clone(&opaque)));
        STAGE.with_borrow(|s| {
            let [shadow, img] = s.frame.items.as_slice() else { panic!() };
            let occluded = shadow.hidden_by(img, 1.).unwrap();
            assert_eq!(occluded, rect(0., 0., WIDE, HIGH));
            assert_eq!(around(shadow.clip, occluded).count(), 0);
        });

        reset();
        begin(rect(0., 0., WIDE, HIGH), 1.);
        loom_shadow(0., 0., WIDE, HIGH, 0., 0., 0., 0., -4., 0., 18., 0., false, 0x00000040);
        super::super::image(media::Draw::whole(rect(0., 0., WIDE, HIGH), Arc::clone(&translucent)));
        STAGE.with_borrow(|s| {
            let [shadow, img] = s.frame.items.as_slice() else { panic!() };
            assert_eq!(shadow.hidden_by(img, 1.), None);
        });
        reset();
    }

    const ALL: [f32; 4] = [0., 0., WIDE, HIGH];
    const CELL: [f32; 4] = [20.3, 16.7, 96.4, 71.9];

    #[derive(Clone, Copy, Debug)]
    struct Photo {
        under: [f32; 4],
        under_radius: f32,
        under_color: u32,
        at: [f32; 4],
        image: [f32; 4],
        radius: f32,
        opacity: f32,
        clips: [[f32; 4]; 2],
        has_hole: bool,
    }

    const PHOTO: Photo = Photo { under: CELL, under_radius: 0., under_color: 0xff3020ff, at: CELL, image: CELL, radius: 0., opacity: 1., clips: [ALL, ALL], has_hole: false };

    impl Photo {
        fn items(self) -> [Item; 2] {
            let texel = |at: usize| {
                let (x, y) = (at % 40, at / 40);
                if self.has_hole && x < 12 && y < 12 { [0; 4] } else { [(x * 6) as u8, (y * 8) as u8, (200 - x * 3) as u8, 255] }
            };
            let image = BgraImage::keep_premultiplied(40, 30, (0..40 * 30).flat_map(texel).collect()).unwrap();
            let data = Arc::new(RenderImage::from_frames([ImageFrame { image, delay: Duration::ZERO }]));
            let [under, at, image, under_clip, clip] = [self.under, self.at, self.image, self.clips[0], self.clips[1]].map(|[x, y, w, h]| rect(x, y, w, h));
            let color = |color| rgba(color).into();
            let quad = Shape::Quad(under, Corners::all(px(self.under_radius)), Fill::Solid(color(self.under_color)), Edges::all(px(self.under_radius / 4.)), color(0x2040ffff));
            let draw = media::Draw { bounds: at, image, radii: Corners::all(px(self.radius)), opacity: self.opacity, data };
            [(under_clip, quad), (clip, Shape::Image(draw))].map(|(clip, shape)| Item { clip, shape, curve: CornerCurve::Circular })
        }

        fn drawn(self, scale: f32, is_apart: bool, has_under: bool) -> Vec<u8> {
            reset();
            begin(rect(0., 0., WIDE, HIGH), scale);
            loom_quad(0., 0., WIDE, HIGH, 0., 0., 0., 0., 0xe8e2d0ff, 0., 0);
            let [under, photo] = self.items();
            if has_under {
                STAGE.with_borrow_mut(|s| s.frame.items.push(under));
            }
            if is_apart {
                loom_quad(0., 0., 1., 1., 0., 0., 0., 0., 0, 0., 0);
            }
            STAGE.with_borrow_mut(|s| s.frame.items.push(photo));
            drawn(end(), scale)
        }

        fn check(self, scale: f32, is_hidden: bool) {
            let [under, photo] = self.items();
            assert_eq!(under.hidden_by(&photo, scale), is_hidden.then_some(under.clip), "{self:?} at {scale}");
            let whole = self.drawn(scale, true, true);
            assert!(self.drawn(scale, false, true) == whole, "{self:?} at {scale}");
            assert_eq!(self.drawn(scale, false, false) == whole, is_hidden, "{self:?} at {scale}");
        }
    }

    #[test]
    fn a_box_right_under_an_opaque_photo_is_left_out_without_visual_change() {
        let _guard = exclusive();
        let hidden = [
            PHOTO,
            Photo { under: [20., 16., 96., 72.], at: [20., 16., 96., 72.], image: [20., 16., 96., 72.], ..PHOTO },
            Photo { image: [10.1, 6.2, 120.7, 95.3], ..PHOTO },
            Photo { image: [10.1, 6.2, 120.7, 95.3], clips: [CELL; 2], ..PHOTO },
            Photo { clips: [[24.4, 20.6, 60.2, 41.3]; 2], ..PHOTO },
            Photo { under: [30.2, 25.3, 40.7, 33.1], ..PHOTO },
            Photo { under_radius: 8., ..PHOTO },
            Photo { under_color: 0xff302080, ..PHOTO },
            Photo { under: [-12.6, -9.3, 96.4, 71.9], at: [-12.6, -9.3, 96.4, 71.9], image: [-12.6, -9.3, 96.4, 71.9], ..PHOTO },
            Photo { under: [20.3, 16.7, 17.2, 12.9], at: [20.3, 16.7, 17.2, 12.9], image: [20.3, 16.7, 17.2, 12.9], ..PHOTO },
        ];
        let seen = [
            Photo { has_hole: true, ..PHOTO },
            Photo { opacity: 0.5, ..PHOTO },
            Photo { opacity: 0., ..PHOTO },
            Photo { radius: 8., ..PHOTO },
            Photo { under: [20.3, 16.7, 98.4, 71.9], ..PHOTO },
            Photo { image: [20.3, 16.7, 90.1, 71.9], ..PHOTO },
            Photo { clips: [ALL, [20.3, 16.7, 50.2, 71.9]], ..PHOTO },
            Photo { under: [10., 16., 10.4, 20.], at: [10.4, 16., 10., 20.], image: [10.4, 16., 10., 20.], clips: [[5., 16., 5.3, 20.]; 2], ..PHOTO },
        ];
        for scale in SCALES {
            hidden.into_iter().for_each(|photo| photo.check(scale, true));
            seen.into_iter().for_each(|photo| photo.check(scale, false));
        }
        reset();
    }

    type Upload<'a> = gpui::Result<Option<(Size<DevicePixels>, Cow<'a, [u8]>)>>;

    #[derive(Clone, Default)]
    struct Notes {
        is_full: Rc<Cell<bool>>,
        quads: Rc<RefCell<Vec<usize>>>,
        backs: Rc<RefCell<Vec<usize>>>,
    }

    struct Atlas(Rc<dyn PlatformAtlas>, Notes);

    impl PlatformAtlas for Atlas {
        fn get_or_insert_with<'a>(&self, key: AtlasKey, build: &mut dyn FnMut() -> Upload<'a>) -> gpui::Result<Option<AtlasTile>> {
            if self.1.is_full.get() { Err(std::io::Error::other("the atlas is full").into()) } else { self.0.get_or_insert_with(key, build) }
        }

        fn remove(&self, key: &AtlasKey) {
            self.0.remove(key);
        }

        fn remove_where(&self, predicate: &mut dyn FnMut(&AtlasKey) -> bool) {
            self.0.remove_where(predicate);
        }

        fn texture_bytes(&self, texture_id: AtlasTextureId) -> usize {
            self.0.texture_bytes(texture_id)
        }

        fn take_glyphs_invalidated(&self) -> bool {
            self.0.take_glyphs_invalidated()
        }
    }

    struct Partly {
        renderer: CpuRenderer,
        pixels: Vec<u32>,
        notes: Notes,
    }

    impl PlatformHeadlessRenderer for Partly {
        fn render_scene_to_image(&mut self, scene: &gpui::Scene, size: Size<DevicePixels>) -> gpui::Result<BgraImage> {
            let [width, height] = [size.width, size.height].map(|side| side.0 as usize);
            self.pixels.resize(width * height, 0);
            self.renderer.draw(scene, Canvas::new(&mut self.pixels, width, height), 1);
            self.notes.quads.borrow_mut().push(scene.quads.len());
            let first = scene.quads.first().and_then(|quad| quad.background.as_solid());
            self.notes.backs.borrow_mut().push(scene.quads.iter().filter(|quad| quad.background.as_solid() == first).count());
            BgraImage::from_bgra(width as u32, height as u32, self.pixels.iter().flat_map(|pixel| pixel.to_le_bytes()).collect())
        }

        fn render_scene(&mut self, _: &gpui::Scene, _: Size<DevicePixels>) -> gpui::Result<()> {
            Ok(())
        }

        fn sprite_atlas(&self) -> Rc<dyn PlatformAtlas> {
            Rc::new(Atlas(self.renderer.sprite_atlas().clone(), self.notes.clone()))
        }

        fn supports_backdrop_effects(&self) -> bool {
            false
        }
    }

    fn copy(item: &Item) -> Item {
        let shape = match &item.shape {
            Shape::Quad(bounds, radii, fill, edges, border) => Shape::Quad(*bounds, *radii, *fill, *edges, *border),
            Shape::Image(draw) => Shape::Image(media::Draw { bounds: draw.bounds, image: draw.image, radii: draw.radii, opacity: draw.opacity, data: Arc::clone(&draw.data) }),
            _ => panic!(),
        };
        Item { clip: item.clip, shape, curve: item.curve }
    }

    struct Film {
        cx: TestAppContext,
        window: gpui::WindowHandle<Shown>,
        scale: f32,
        notes: Notes,
    }

    impl Film {
        fn new(scale: f32) -> Self {
            let notes = Notes::default();
            let kept = notes.clone();
            let factory = move || Ok(Some(Box::new(Partly { renderer: CpuRenderer::default(), pixels: Vec::new(), notes: kept.clone() }) as Box<dyn PlatformHeadlessRenderer>));
            let mut cx = TestAppContext::builder().with_text_system(gpui_platform::current_text_system()).with_renderer_factory(factory).build();
            let scene = Self::scene(&[], scale, false);
            let window = cx.open_headless_window(size(px(WIDE), px(HIGH)), |_, cx| cx.new(|_| Shown(scene))).unwrap();
            cx.platform().window(window.into()).unwrap().simulate_scale_factor_change(scale);
            Self { cx, window, scale, notes }
        }

        fn scene(items: &[Item], scale: f32, is_apart: bool) -> Scene {
            reset();
            begin(rect(0., 0., WIDE, HIGH), scale);
            loom_quad(0., 0., WIDE, HIGH, 0., 0., 0., 0., 0xe8e2d0ff, 0., 0);
            for item in items {
                if is_apart {
                    loom_quad(0., 0., 1., 1., 0., 0., 0., 0., 0, 0., 0);
                }
                STAGE.with_borrow_mut(|s| s.frame.items.push(copy(item)));
            }
            end()
        }

        fn show(&mut self, items: &[Item], is_apart: bool) -> (Vec<u8>, usize) {
            let scene = Self::scene(items, self.scale, is_apart);
            self.cx.update_window(self.window.into(), |view, window, cx| {
                view.downcast::<Shown>().unwrap().update(cx, |shown, cx| {
                    shown.0 = scene;
                    cx.notify();
                });
                window.draw(cx).clear(cx);
            }).unwrap();
            let picture = self.cx.capture_screenshot(self.window.into()).unwrap().into_bytes();
            (picture, self.notes.quads.borrow().last().unwrap() - self.notes.backs.borrow().last().unwrap())
        }
    }

    #[test]
    fn a_box_comes_back_when_the_photo_over_it_goes_moves_or_lets_light_through() {
        let _guard = exclusive();
        for scale in SCALES {
            let [under, one] = PHOTO.items();
            let [_, other] = PHOTO.items();
            let [_, clear] = Photo { has_hole: true, ..PHOTO }.items();
            let mut aside = copy(&one);
            let Shape::Image(draw) = &mut aside.shape else { panic!() };
            (draw.bounds.origin.x, draw.image.origin.x) = (px(60.3), px(60.3));
            let mut fresh = Film::new(scale);
            let mut film = Film::new(scale);
            let mut frame = |photo: Option<&Item>, is_drawn: bool| {
                let items: Vec<_> = [Some(&under), photo].into_iter().flatten().map(copy).collect();
                let (picture, boxes) = film.show(&items, false);
                assert!(picture == fresh.show(&items, true).0, "{scale}");
                assert_eq!(boxes, usize::from(is_drawn), "{scale}");
            };
            for (photo, is_drawn) in [(None, true), (Some(&one), false), (Some(&one), false), (None, true), (Some(&one), false), (Some(&clear), true), (Some(&other), false), (Some(&clear), true), (Some(&aside), true), (Some(&one), false), (None, true)] {
                frame(photo, is_drawn);
            }
            for turn in 0..6 {
                let [_, live] = Photo { has_hole: turn % 2 == 1, ..PHOTO }.items();
                frame(Some(&live), turn % 2 == 1);
            }
        }
        reset();
    }

    #[test]
    fn a_box_is_drawn_while_the_photo_over_it_finds_no_place() {
        let _guard = exclusive();
        let [under, photo] = PHOTO.items();
        let mut film = Film::new(1.);
        film.notes.is_full.set(true);
        let alone = film.show(std::slice::from_ref(&under), false).0;
        let items = [under, photo];
        film.show(&items, false);
        for _ in 0..3 {
            assert!(film.show(&items, false) == (alone.clone(), 1));
        }
        reset();
    }

    fn number(state: &mut u64, below: f32) -> f32 {
        *state = state.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
        (*state >> 40) as f32 / (1u64 << 24) as f32 * below
    }

    impl Film {
        fn play(&mut self, items: &[Item], is_plain: bool) -> (Vec<u8>, usize) {
            reset();
            begin(rect(0., 0., WIDE, HIGH), self.scale);
            if is_plain {
                loom_quad(0., 0., WIDE, HIGH / 2., 0., 0., 0., 0., 0xe8e2d0ff, 0., 0);
                loom_quad(0., HIGH / 2., WIDE, HIGH / 2., 0., 0., 0., 0., 0xe8e2d0ff, 0., 0);
            } else {
                loom_quad(0., 0., WIDE, HIGH, 0., 0., 0., 0., 0xe8e2d0ff, 0., 0);
            }
            for item in items {
                if is_plain {
                    loom_quad(0., 0., 1., 1., 0., 0., 0., 0., 0, 0., 0);
                }
                STAGE.with_borrow_mut(|s| s.frame.items.push(copy(item)));
            }
            let scene = end();
            self.cx.update_window(self.window.into(), |view, window, cx| {
                view.downcast::<Shown>().unwrap().update(cx, |shown, cx| {
                    shown.0 = scene;
                    cx.notify();
                });
                window.draw(cx).clear(cx);
            }).unwrap();
            let picture = self.cx.capture_screenshot(self.window.into()).unwrap().into_bytes();
            (picture, self.notes.quads.borrow().last().copied().unwrap())
        }
    }

    #[test]
    fn photos_that_fly_over_each_other_look_the_same_without_what_they_hide() {
        let _guard = exclusive();
        let mut state = 7;
        for scale in SCALES {
            let photos: Vec<_> = (0..9).map(|index| Photo { has_hole: index == 4, ..PHOTO }.items()).collect();
            let (mut film, mut plain) = (Film::new(scale), Film::new(scale));
            let mut most = 0;
            for frame in 0..24 {
                let mut items = Vec::new();
                for [under, photo] in photos.iter().skip(frame % 3) {
                    let side = 30. + number(&mut state, 60.);
                    let at = rect(number(&mut state, 190.) - 40., number(&mut state, 160.) - 40., side, side);
                    let clip = if frame % 5 == 4 { rect(10.3, 7.6, 150.1, 120.7) } else { rect(0., 0., WIDE, HIGH) };
                    let (mut under, mut photo) = (copy(under), copy(photo));
                    let (Shape::Quad(bounds, ..), Shape::Image(draw)) = (&mut under.shape, &mut photo.shape) else { panic!() };
                    (*bounds, draw.bounds, draw.image) = (at, at, at);
                    (under.clip, photo.clip) = (clip, clip);
                    items.extend([under, photo]);
                }
                let (picture, quads) = film.play(&items, false);
                assert!(picture == plain.play(&items, true).0, "{scale} {frame}");
                most = most.max(quads);
            }
            assert!(most > 8, "{scale} {most}");
        }
        reset();
    }

    #[derive(Clone, Copy, Debug)]
    struct Back {
        color: u32,
        radius: f32,
        border: f32,
        photo: Photo,
        is_grouped: bool,
    }

    impl Back {
        fn record(self, scale: f32, is_plain: bool) -> bool {
            reset();
            begin(rect(0., 0., WIDE, HIGH), scale);
            loom_quad(0., 0., WIDE, HIGH, self.radius, self.radius, self.radius, self.radius, self.color, self.border, 0x2040ffff);
            if is_plain {
                STAGE.with_borrow_mut(|s| s.frame.items.insert(0, Item { clip: rect(0., 0., 1., 1.), shape: Shape::Quad(rect(0., 0., 1., 1.), Corners::default(), Fill::Solid(rgba(0).into()), Edges::default(), rgba(0).into()), curve: CornerCurve::Circular }));
            }
            let [_, photo] = self.photo.items();
            STAGE.with_borrow_mut(|s| {
                if self.is_grouped {
                    s.frame.items.push(Item { clip: rect(0., 0., WIDE, HIGH), shape: Shape::Group(super::super::Group::Over(0.5), rect(0., 0., WIDE, HIGH)), curve: CornerCurve::Circular });
                }
                s.frame.items.push(photo);
                Open::under(&s.frame.items, scale).is_some()
            })
        }
    }

    #[test]
    fn a_background_stays_whole_unless_an_opaque_photo_covers_a_part_of_it() {
        let _guard = exclusive();
        let large = [8.3, 9.7, 160.4, 130.9];
        let photo = Photo { at: large, image: large, ..PHOTO };
        let back = Back { color: 0xe8e2d0ff, radius: 0., border: 0., photo, is_grouped: false };
        let cases = [
            (back, true),
            (Back { photo: Photo { image: [8.3, 9.7, 160.4, 100.2], ..photo }, ..back }, true),
            (Back { photo: Photo { clips: [ALL, [20.1, 30.2, 120.3, 90.4]], ..photo }, ..back }, true),
            (Back { color: 0xe8e2d080, ..back }, false),
            (Back { radius: 20., ..back }, false),
            (Back { border: 3., ..back }, false),
            (Back { photo: Photo { opacity: 0.5, ..photo }, ..back }, false),
            (Back { photo: Photo { radius: 40., ..photo }, ..back }, false),
            (Back { photo: Photo { has_hole: true, ..photo }, ..back }, false),
        ];
        for scale in SCALES {
            for (back, is_cut) in cases {
                assert!(!back.record(scale, true), "{back:?} at {scale}");
                let plain = drawn(end(), scale);
                assert_eq!(back.record(scale, false), is_cut, "{back:?} at {scale}");
                assert!(drawn(end(), scale) == plain, "{back:?} at {scale}");
            }
            assert!(!Back { is_grouped: true, ..back }.record(scale, false));
        }
        reset();
    }

    #[test]
    fn nothing_is_missing_when_photos_find_no_place_for_the_first_time() {
        let _guard = exclusive();
        for scale in SCALES {
            let items: Vec<_> = [[10., 10.], [50., 40.], [70., 20.]].into_iter().flat_map(|[x, y]| {
                let at = [x, y, 90., 90.];
                Photo { under: at, at, image: at, ..PHOTO }.items()
            }).collect();
            let boxes: Vec<_> = items.iter().step_by(2).map(copy).collect();
            let mut film = Film::new(scale);
            let whole = film.play(&boxes, true).0;
            film.notes.is_full.set(true);
            for _ in 0..3 {
                assert!(film.play(&items, false).0 == whole, "{scale}");
            }
        }
        reset();
    }

    #[test]
    fn the_open_part_of_a_background_holds_every_pixel_that_no_photo_covers() {
        let _guard = exclusive();
        let mut state = 3;
        for (scale, wide, high) in [(1., 1800., 1360.), (1.25, 640., 470.), (2., 1024., 97.), (1.5, 11., 400.)] {
            for count in [1, 4, 30] {
                reset();
                begin(rect(0., 0., wide, high), scale);
                loom_quad(0., 0., wide, high, 0., 0., 0., 0., 0xe8e2d0ff, 0., 0);
                let mut items = STAGE.with_borrow_mut(|s| std::mem::take(&mut s.frame.items));
                for _ in 0..count {
                    let at = [number(&mut state, wide * 1.2) - wide * 0.2, number(&mut state, high * 1.2) - high * 0.2, 20. + number(&mut state, wide / 2.), 20. + number(&mut state, high / 2.)];
                    let [_, photo] = Photo { at, image: at, clips: [[0., 0., wide, high]; 2], ..PHOTO }.items();
                    items.push(photo);
                }
                let [across, down] = [wide, high].map(|side| snapped(px(side), scale) as usize);
                let mut painted = vec![0u8; across * down];
                let mut fill = |area: Area, value: u8| {
                    let [left, top, right, bottom] = area.map(|edge| edge.max(0.) as usize);
                    for row in top.min(down)..bottom.min(down) {
                        painted[row * across + left.min(across)..row * across + right.min(across)].iter_mut().for_each(|pixel| *pixel += value);
                    }
                };
                let Some(open) = Open::under(&items, scale) else { continue };
                open.rectangles(scale, |part| fill(on_device(part, scale), 1));
                assert!(painted.iter().all(|times| *times <= 1));
                let mut fill = |area: Area, value: u8| {
                    let [left, top, right, bottom] = area.map(|edge| edge.max(0.) as usize);
                    for row in top.min(down)..bottom.min(down) {
                        painted[row * across + left.min(across)..row * across + right.min(across)].iter_mut().for_each(|pixel| *pixel |= value);
                    }
                };
                for item in &items[1..] {
                    let Shape::Image(draw) = &item.shape else { panic!() };
                    fill(on_device(draw.bounds.intersect(&item.clip), scale), 2);
                }
                assert!(painted.iter().all(|seen| *seen > 0), "{scale} {wide} {count}");
            }
        }
        reset();
    }

    #[test]
    fn a_box_is_under_a_photo_when_it_has_no_device_pixel_of_its_own() {
        let _guard = exclusive();
        let area = |[left, top, right, bottom]: [f32; 4], scale: f32| [left, top, right - left, bottom - top].map(|length| length / scale);
        for scale in SCALES {
            let edges = [30.55, 20.55, 100.45, 80.45];
            for (side, out) in [-1., -1., 1., 1.].into_iter().enumerate() {
                for (beyond, is_hidden) in [(0.04, true), (0.06, false)] {
                    let mut wider = edges;
                    wider[side] += out * beyond;
                    Photo { under: area(wider, scale), at: area(edges, scale), image: area(edges, scale), ..PHOTO }.check(scale, is_hidden);
                }
            }
        }
        reset();
    }
}
