use super::{Fill, Frame, Group, Item, Shape, Stage, carry::is_kept, soft::boundless, stage};
use crate::desktop::{media::{Draw, LoomPhoto}, window::loom_host_redraw};
use gpui::{Bounds, Pixels, Point, point, px};
use safer_ffi::prelude::*;
use std::sync::Arc;

#[derive(Default)]
pub(super) struct Replay {
    number: u32,
    last: Option<Arc<Frame>>,
    open: Option<Open>,
    photos: Vec<LoomPhoto>,
    is_lost: bool,
    was_lost: bool,
}

struct Open {
    start: usize,
    depth: usize,
    outer: Bounds<Pixels>,
    view: Option<Bounds<Pixels>>,
    is_whole: bool,
    is_cut: bool,
}

#[derive_ReprC]
#[repr(C)]
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct LoomStretch {
    pub start: u32,
    pub end: u32,
    pub whole: bool,
    pub cut: bool,
    pub stays: bool,
}

impl Replay {
    pub(super) fn number(&self) -> u32 {
        self.number
    }

    pub(super) fn begin(&mut self) {
        self.number = self.number.wrapping_add(1);
        (self.open, self.was_lost, self.is_lost) = (None, self.is_lost, false);
    }

    pub(super) fn keep(&mut self, frame: Option<Arc<Frame>>) -> Option<Arc<Frame>> {
        self.open = None;
        std::mem::replace(&mut self.last, frame)
    }

    pub(super) fn is_lost(&self) -> bool {
        self.is_lost
    }

    pub(super) fn is_movable(&self) -> bool {
        !self.was_lost && self.last.iter().flat_map(|last| last.items.iter().rev()).all(is_kept)
    }

    pub(super) fn record(&mut self, item: usize, photo: LoomPhoto) {
        if let Some(open) = &self.open {
            self.photos.push(LoomPhoto { item: (item - open.start) as u32, ..photo });
        }
    }

    pub(super) fn lose(&mut self) {
        self.is_lost = true;
        if let Some(open) = &mut self.open {
            open.is_whole = false;
        }
    }

    pub(super) fn look_behind(&mut self, item: usize) {
        if self.open.as_ref().is_some_and(|open| item < open.start) {
            self.lose();
        }
    }

    pub(super) fn cut(&mut self, whole: &Bounds<Pixels>, clip: &Bounds<Pixels>) {
        if let Some(open) = &mut self.open {
            open.is_cut |= *clip == open.outer && (!is_within(whole, clip) || whole == clip);
        }
    }

    pub(super) fn cull(&mut self, clip: Option<&Bounds<Pixels>>) {
        match (&mut self.open, clip) {
            (Some(open), Some(clip)) => open.is_cut |= *clip == open.outer,
            (_, None) => self.lose(),
            _ => {}
        }
    }
}

fn is_within(inner: &Bounds<Pixels>, outer: &Bounds<Pixels>) -> bool {
    inner.left() >= outer.left() && inner.top() >= outer.top() && inner.right() <= outer.right() && inner.bottom() <= outer.bottom()
}

fn shared(clip: &Bounds<Pixels>, outer: &Bounds<Pixels>) -> Bounds<Pixels> {
    if clip.intersects(outer) { clip.intersect(outer) } else { Bounds::new(outer.origin, Default::default()) }
}

pub(super) fn moves(item: &Item) -> bool {
    match &item.shape {
        Shape::Quad(..) | Shape::Shadow(..) | Shape::Path(..) | Shape::Text(..) | Shape::Image(_) => true,
        Shape::Group(group, _) => matches!(group, Group::Keep { .. } | Group::Mask),
        _ => false,
    }
}

#[inline]
pub(super) fn moved(shape: &Shape, by: Point<Pixels>, stops: impl FnOnce(u32, u16) -> u32) -> Option<Shape> {
    let filled = |fill: &Fill| match *fill {
        Fill::Gradient { angle, start, len } => Fill::Gradient { angle, start: stops(start, len), len },
        solid => solid,
    };
    Some(match shape {
        Shape::Quad(bounds, radii, fill, border, color) => Shape::Quad(*bounds + by, *radii, filled(fill), *border, *color),
        Shape::Path(outline, fill) if by == Point::default() => Shape::Path(outline.clone(), filled(fill)),
        Shape::Shadow(bounds, radii, shadow) => Shape::Shadow(*bounds + by, *radii, shadow.clone()),
        Shape::Text(block, line, x, baseline, scale, zooms, opacity, ink) => {
            Shape::Text(block.clone(), *line, x + f32::from(by.x), baseline + f32::from(by.y), *scale, *zooms, *opacity, *ink)
        }
        Shape::Image(draw) => Shape::Image(Draw { bounds: draw.bounds + by, image: draw.image + by, radii: draw.radii, opacity: draw.opacity, data: Arc::clone(&draw.data) }),
        Shape::Group(group, bounds) => Shape::Group(*group, *bounds + by),
        _ => return None,
    })
}

impl Stage {
    pub(super) fn is_layered(&self) -> bool {
        self.depth() > 0 || self.layers.is_open()
    }

    fn replay(&mut self, start: usize, end: usize, by: Point<Pixels>, crosses: bool) -> Option<LoomStretch> {
        let outer = *self.clips.last()?;
        let last = self.replay.last.clone()?;
        let items = last.items.get(start..end)?;
        if self.is_layered() || self.replay.open.is_some() || self.blend.is_some() || self.frame.items.len() + items.len() > super::MAX_ITEMS {
            return None;
        }
        if items.iter().any(|item| matches!(&item.shape, Shape::Path(outline, _) if by != Point::default() || self.keeps_steps(&outline.area))) {
            return None;
        }
        let from = self.frame.items.len();
        let mut is_same = from == start;
        let mut cuts = last.cuts[last.cuts.partition_point(|(at, _)| (*at as usize) < start)..].iter().peekable();
        for (index, item) in (start..).zip(items) {
            let mut shape = moved(&item.shape, by, |start, len| {
                let at = self.frame.stops.len() as u32;
                self.frame.stops.extend_from_slice(&last.stops[start as usize..start as usize + len as usize]);
                at
            })?;
            if let Shape::Text(_, _, _, _, scale, zooms, ..) = &mut shape {
                *zooms = self.zooms(*scale);
                is_same &= *scale == 1.;
            }
            let whole = cuts.next_if(|(at, _)| *at as usize == index).map(|(_, whole)| *whole);
            let clip = match whole {
                None if item.clip == outer => outer,
                whole => whole.unwrap_or(item.clip) + by,
            };
            let is_cut = clip != outer && !is_within(&clip, &outer);
            if is_cut && !(crosses && !matches!(item.shape, Shape::Group(..))) {
                return None;
            }
            if is_cut {
                self.frame.cuts.push((self.frame.items.len() as u32, clip));
            }
            let clip = if is_cut { shared(&clip, &outer) } else { clip };
            is_same &= clip == item.clip;
            self.frame.items.push(Item { clip, shape, curve: item.curve });
        }
        let end = self.frame.items.len();
        if is_same && end > from {
            self.frame.known.push((from as u32, end as u32));
        }
        Some(LoomStretch { start: from as u32, end: end as u32, whole: true, cut: false, stays: false })
    }
}

#[ffi_export]
pub fn loom_replay_number() -> u32 {
    stage(|s| s.replay.number)
}

#[ffi_export]
pub fn loom_record_begin() {
    stage(|s| {
        let outer = s.clips.last().copied().unwrap_or_default();
        let is_whole = !s.is_layered() && s.blend.is_none() && s.stops.is_empty() && !outer.is_empty();
        s.replay.photos.clear();
        s.replay.open = Some(Open { start: s.frame.items.len(), depth: s.clips.len(), outer, view: None, is_whole, is_cut: false });
    });
}

#[ffi_export]
pub fn loom_record_begin_uncut() {
    loom_record_begin();
    stage(|s| {
        s.clips.push(boundless());
        let depth = s.clips.len();
        if let Some(open) = &mut s.replay.open {
            (open.view, open.outer, open.depth) = (Some(open.outer), boundless(), depth);
        }
    });
}

#[ffi_export]
pub fn loom_record_end() -> LoomStretch {
    stage(|s| {
        let Some(open) = s.replay.open.take() else { return LoomStretch::default() };
        let items = s.frame.items.get(open.start..).unwrap_or_default();
        let mut whole = open.is_whole && open.depth == s.clips.len() && s.clips.last() == Some(&open.outer) && !s.is_layered() && items.iter().all(moves);
        let stays = items.iter().any(|item| matches!(item.shape, Shape::Path(..)));
        if let Some(view) = open.view {
            s.clips.pop();
            let Frame { items, cuts, .. } = &mut s.frame;
            for (index, item) in items.iter_mut().enumerate().skip(open.start) {
                if item.clip == open.outer {
                    item.clip = view;
                } else if !is_within(&item.clip, &view) {
                    whole &= !matches!(item.shape, Shape::Group(..));
                    cuts.push((index as u32, item.clip));
                    item.clip = shared(&item.clip, &view);
                }
            }
        }
        LoomStretch { start: open.start as u32, end: s.frame.items.len() as u32, whole, cut: open.is_cut, stays }
    })
}

#[ffi_export]
pub fn loom_record_photo(index: u32) -> LoomPhoto {
    stage(|s| s.replay.photos.get(index as usize).copied().unwrap_or_default())
}

#[ffi_export]
pub fn loom_replay(number: u32, start: u32, end: u32, dx: f32, dy: f32) -> LoomStretch {
    replay(number, start, end, point(px(dx), px(dy)), false)
}

#[ffi_export]
pub fn loom_replay_across(number: u32, start: u32, end: u32, dx: f32, dy: f32) -> LoomStretch {
    replay(number, start, end, point(px(dx), px(dy)), true)
}

fn replay(number: u32, start: u32, end: u32, by: Point<Pixels>, crosses: bool) -> LoomStretch {
    let (shown, zooms) = stage(|s| {
        if s.replay.number != number.wrapping_add(1) {
            return (LoomStretch::default(), false);
        }
        let (items, stops, scales, cuts) = (s.frame.items.len(), s.frame.stops.len(), s.text_scales[0].len(), s.frame.cuts.len());
        let Some(shown) = s.replay(start as usize, end as usize, by, crosses) else {
            s.frame.cuts.truncate(cuts);
            s.frame.items.truncate(items);
            s.frame.stops.truncate(stops);
            s.text_scales[0].truncate(scales);
            return (LoomStretch::default(), false);
        };
        if s.carry.is_open() {
            s.carry.copied(&s.frame.items[items..], items, s.clips.last().copied().unwrap_or_default());
        }
        (shown, s.frame.items[items..].iter().any(|item| matches!(item.shape, Shape::Text(_, _, _, _, _, true, ..))))
    });
    if zooms {
        loom_host_redraw();
    }
    shown
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::desktop::stage::{
        LoomSpeck, STAGE, Scene, begin, conic::{LoomConic, loom_conic}, end, layer::{loom_fade_begin, loom_fade_end, loom_round_begin, loom_round_end}, loom_clip_pop, loom_clip_push, loom_gradient, loom_gradient_stop, loom_group_begin,
        loom_group_end, loom_group_next, loom_path_begin, loom_path_close, loom_path_fill, loom_path_line, loom_path_move, loom_quad, loom_specks, loom_text_paint, rect, reset,
    };
    use crate::desktop::{glass::set_window_effects, media::tests::exclusive, text};

    fn frame(record: impl FnOnce()) -> Scene {
        begin(rect(0., 0., 200., 200.), 1.);
        loom_quad(0., 0., 200., 200., 0., 0., 0., 0., 0x101010ff, 0., 0);
        record();
        end()
    }

    fn row(y: f32) {
        loom_quad(10., y, 100., 40., 6., 6., 6., 6., 0x3390ecff, 0., 0);
        loom_clip_push(20., y + 5., 50., 20.);
        loom_quad(15., y, 80., 30., 0., 0., 0., 0., 0xff0000ff, 0., 0);
        loom_clip_pop();
    }

    fn recorded(paint: impl FnOnce()) -> LoomStretch {
        loom_record_begin();
        paint();
        loom_record_end()
    }

    fn places(scene: &Scene) -> Vec<(Bounds<Pixels>, Bounds<Pixels>)> {
        scene
            .items()
            .iter()
            .map(|item| match &item.shape {
                Shape::Quad(bounds, ..) => (item.clip, *bounds),
                _ => panic!("only quads are recorded here"),
            })
            .collect()
    }

    #[test]
    fn a_replayed_row_matches_a_painted_one() {
        reset();
        let (mut row_at, mut number) = (LoomStretch::default(), 0);
        frame(|| {
            row_at = recorded(|| row(50.));
            number = loom_replay_number();
        });
        assert!(row_at.whole);
        let replayed = frame(|| assert!(loom_replay(number, row_at.start, row_at.end, 0., -20.).whole));
        let painted = frame(|| row(30.));
        assert_eq!(places(&replayed), places(&painted));
        assert_eq!(places(&replayed).len(), 3);
        reset();
    }

    #[test]
    fn a_replayed_picture_keeps_its_opacity() {
        reset();
        let pixels = gpui::BgraImage::from_bgra(1, 1, vec![0, 0, 255, 255]).unwrap();
        let data = Arc::new(gpui::RenderImage::from_frames([gpui::ImageFrame { image: pixels, delay: std::time::Duration::ZERO }]));
        let picture = |y: f32| {
            let whole = rect(10., y, 40., 40.);
            crate::desktop::stage::image(Draw { opacity: 0.5, ..Draw::whole(whole, data.clone()) });
        };
        let (mut row_at, mut number) = (LoomStretch::default(), 0);
        frame(|| {
            row_at = recorded(|| picture(50.));
            number = loom_replay_number();
        });
        let replayed = frame(|| assert!(loom_replay(number, row_at.start, row_at.end, 0., -20.).whole));
        let painted = frame(|| picture(30.));
        assert!(replayed.items()[1].shape == painted.items()[1].shape);
        reset();
    }

    #[test]
    fn a_path_is_replayed_only_where_it_was() {
        let icon = |y: f32| {
            loom_path_begin();
            loom_path_move(20., y);
            loom_path_line(60., y + 10.);
            loom_path_line(30., y + 40.);
            loom_path_close();
            loom_gradient(90.);
            loom_gradient_stop(0., 0xff0000ff);
            loom_gradient_stop(1., 0x0000ffff);
            loom_path_fill(0, false);
        };
        reset();
        let (mut row_at, mut number) = (LoomStretch::default(), 0);
        let painted = frame(|| {
            row_at = recorded(|| icon(50.));
            number = loom_replay_number();
        });
        assert!(row_at.whole);
        let replayed = frame(|| {
            loom_gradient(0.);
            loom_gradient_stop(0., 0x00ff00ff);
            loom_gradient_stop(1., 0x00ff00ff);
            loom_quad(0., 0., 5., 5., 0., 0., 0., 0., 0, 0., 0);
            row_at = loom_replay(number, row_at.start, row_at.end, 0., 0.);
            number = loom_replay_number();
        });
        assert!(row_at.whole);
        let (Shape::Path(before, _), Shape::Path(after, Fill::Gradient { start, len, .. })) = (&painted.items()[1].shape, &replayed.items()[2].shape) else { panic!() };
        assert!(before == after);
        assert_eq!(before.area, after.area);
        assert!(replayed.stops()[*start as usize..*start as usize + usize::from(*len)] == *painted.stops());
        let scrolled = frame(|| {
            loom_quad(0., 0., 5., 5., 0., 0., 0., 0., 0x00ff00ff, 0., 0);
            assert!(!loom_replay(number, row_at.start, row_at.end, 0., -20.).whole);
        });
        assert_eq!((scrolled.items().len(), scrolled.stops().len()), (2, 0));
        reset();
    }

    #[test]
    fn only_the_last_frame_is_replayed() {
        reset();
        let (mut row_at, mut number) = (LoomStretch::default(), 0);
        frame(|| {
            row_at = recorded(|| row(50.));
            number = loom_replay_number();
        });
        frame(|| {});
        let scene = frame(|| assert!(!loom_replay(number, row_at.start, row_at.end, 0., 0.).whole));
        assert_eq!(scene.items().len(), 1);
        reset();
    }

    #[test]
    fn a_row_cut_by_the_window_is_replayed_in_its_place() {
        for y in [-10., 300.] {
            reset();
            let (mut row_at, mut number) = (LoomStretch::default(), 0);
            let painted = frame(|| {
                row_at = recorded(|| row(y));
                number = loom_replay_number();
            });
            assert!(row_at.whole && row_at.cut);
            let replayed = frame(|| assert!(loom_replay(number, row_at.start, row_at.end, 0., 0.).whole));
            assert_eq!(places(&replayed), places(&painted));
        }
        reset();
    }

    #[test]
    fn a_row_recorded_uncut_moves_across_both_edges() {
        let seen = |scene: &Scene| places(scene).into_iter().filter(|(clip, bounds)| clip.intersects(bounds)).collect::<Vec<_>>();
        for (from, to) in [(180., 100.), (195., 175.), (230., 170.), (100., -25.), (-20., 5.), (100., 190.)] {
            reset();
            let (mut row_at, mut number) = (LoomStretch::default(), 0);
            let first = frame(|| {
                loom_record_begin_uncut();
                row(from);
                row_at = loom_record_end();
                number = loom_replay_number();
            });
            assert_eq!(seen(&first), seen(&frame(|| row(from))));
            let half = (from + to) / 2.;
            reset();
            frame(|| {
                loom_record_begin_uncut();
                row(from);
                row_at = loom_record_end();
                number = loom_replay_number();
            });
            assert!(row_at.whole && !row_at.cut);
            for (last, y) in [(from, half), (half, to)] {
                let moved = frame(|| {
                    row_at = loom_replay_across(number, row_at.start, row_at.end, 0., y - last);
                    number = loom_replay_number();
                });
                assert!(row_at.whole);
                let at = (number, row_at);
                let painted = STAGE.with_borrow_mut(|s| std::mem::take(s));
                assert_eq!(seen(&moved), seen(&frame(|| row(y))), "{from} to {y}");
                STAGE.with_borrow_mut(|s| *s = painted);
                (number, row_at) = at;
            }
        }
        reset();
    }

    #[test]
    fn the_start_that_is_the_same_ends_at_the_first_change() {
        for (by, color, same) in [(0., 0x101010ff, 5), (0., 0x202020ff, 3), (-1., 0x101010ff, 1)] {
            reset();
            let (mut row_at, mut number) = (LoomStretch::default(), 0);
            let before = frame(|| {
                row_at = recorded(|| row(50.));
                loom_quad(0., 0., 9., 9., 0., 0., 0., 0., 0x101010ff, 0., 0);
                loom_quad(0., 0., 5., 5., 0., 0., 0., 0., 0x303030ff, 0., 0);
                number = loom_replay_number();
            });
            let after = frame(|| {
                assert!(loom_replay_across(number, row_at.start, row_at.end, 0., by).whole);
                loom_quad(0., 0., 9., 9., 0., 0., 0., 0., color, 0., 0);
                loom_quad(0., 0., 5., 5., 0., 0., 0., 0., 0x303030ff, 0., 0);
            });
            assert_eq!(after.frame.as_ref().unwrap().known.len(), usize::from(by == 0.));
            assert_eq!(after.same_start(&before), same);
            assert_eq!(after.items().iter().zip(before.items()).take_while(|(a, b)| a == b).count(), same);
        }
        reset();
    }

    #[test]
    fn only_a_stretch_in_its_place_is_known_to_be_the_same() {
        let quad = |x: f32, color: u32| loom_quad(x, 0., 9., 9., 0., 0., 0., 0., color, 0., 0);
        let compared = |a: &Scene, b: &Scene| a.items().iter().zip(b.items()).take_while(|(a, b)| a == b).count();
        let kept = |before: &dyn Fn() -> LoomStretch, after: &dyn Fn(u32, LoomStretch)| {
            reset();
            let (mut row_at, mut number) = (LoomStretch::default(), 0);
            let first = frame(|| {
                row_at = before();
                number = loom_replay_number();
            });
            let second = frame(|| after(number, row_at));
            assert_eq!(second.same_start(&first), compared(&second, &first));
            (first, second)
        };
        let two = || {
            quad(20., 1);
            recorded(|| (0..2).for_each(|_| quad(40., 2)))
        };
        kept(&two, &|number, row| assert!(loom_replay_across(number, row.start, row.end, 0., 0.).whole));
        kept(&two, &|number, row| {
            quad(20., 1);
            assert!(loom_replay_across(number, row.start, row.end, 0., 0.).whole);
        });
        kept(&two, &|number, row| {
            quad(20., 1);
            assert!(loom_replay_across(number, row.start, row.end, 5., 0.).whole);
        });
        kept(&|| recorded(|| {
            quad(40., 1);
            loom_clip_push(30., 0., 5., 9.);
            quad(20., 2);
            loom_clip_pop();
        }), &|number, row| {
            loom_clip_push(0., 0., 45., 200.);
            assert!(loom_replay_across(number, row.start, row.end, 0., 0.).whole);
            loom_clip_pop();
        });
        let (first, _) = kept(&|| recorded(|| {
            quad(20., 1);
            quad(40., 2);
        }), &|number, row| {
            assert!(loom_replay_across(number, row.start, row.end, 0., 0.).whole);
            STAGE.with_borrow_mut(|s| s.frame.items.pop());
            quad(40., 3);
        });
        let (mut row_at, mut number) = (LoomStretch::default(), 0);
        let other = frame(|| {
            row_at = recorded(|| {
                quad(30., 4);
                quad(40., 2);
            });
            number = loom_replay_number();
        });
        let last = frame(|| assert!(loom_replay_across(number, row_at.start, row_at.end, 0., 0.).whole));
        assert_eq!((last.same_start(&first), last.same_start(&other)), (1, 3));
        reset();
    }

    #[test]
    fn a_text_that_stops_zooming_is_not_the_same() {
        let _guard = exclusive();
        reset();
        text::reset();
        text::tests::install_bundled();
        text::loom_text_begin();
        text::loom_text_span(c"o".into(), c"IBM Plex Sans".into(), 14., 400., 0, 0xff, 0., 0.);
        text::loom_text_line(0, u32::MAX, false, 0, 0);
        let id = text::loom_text_end();
        let (mut row_at, mut number) = (LoomStretch::default(), 0);
        let first = frame(|| {
            row_at = recorded(|| {
                loom_text_paint(id, 0, 96., 104., 0.9, 1., false, 0);
                loom_quad(20., 0., 9., 9., 0., 0., 0., 0., 1, 0., 0);
            });
            number = loom_replay_number();
        });
        let second = frame(|| assert!(loom_replay_across(number, row_at.start, row_at.end, 0., 0.).whole));
        assert!(first.items()[1] != second.items()[1]);
        assert_eq!(second.same_start(&first), 1);
        reset();
        text::reset();
    }

    #[test]
    fn a_wheel_with_other_colors_is_not_the_same() {
        reset();
        let wheel = |colors: [u32; 2]| frame(|| {
            loom_path_begin();
            loom_path_move(10., 10.);
            loom_path_line(30., 30.);
            assert!(crate::desktop::stage::loom_path_cycle(colors.as_slice().into(), 0., 1000.));
            crate::desktop::stage::loom_path_stroke(colors[0], 3., 1, 1);
        });
        let [first, again, other] = [[1, 2], [1, 2], [1, 3]].map(wheel);
        assert!(first.items() == other.items());
        assert!(again.is_same(&first, again.same_start(&first)));
        assert!(!other.is_same(&first, other.same_start(&first)));
        reset();
    }

    #[test]
    fn a_group_ends_the_plain_start() {
        reset();
        let scene = frame(|| {
            loom_quad(20., 0., 9., 9., 0., 0., 0., 0., 1, 0., 0);
            assert!(loom_group_begin(10., 10., 60., 40., true));
            loom_quad(20., 15., 20., 20., 0., 0., 0., 0., 0xff0000ff, 0., 0);
            loom_group_end(1, 0.5);
        });
        assert_eq!([0, 1, 2, 9].map(|same| scene.plain_start(same)), [0, 1, 2, 2]);
        reset();
    }

    #[test]
    fn a_start_with_other_stops_is_not_the_same() {
        reset();
        let [first, second] = [0xff0000ff, 0x00ff00ff].map(|color| frame(|| {
            loom_gradient(0.);
            loom_gradient_stop(0., color);
            loom_gradient_stop(1., 0x0000ffff);
            loom_quad(10., 10., 20., 20., 0., 0., 0., 0., 0, 0., 0);
        }));
        assert!(first.items() == second.items());
        assert_eq!(second.same_start(&first), 0);
        assert!(!second.is_same(&first, 0));
        reset();
    }

    #[test]
    fn a_group_is_not_moved_across_the_edge() {
        let grouped = |y: f32| {
            assert!(loom_group_begin(10., y, 60., 40., true));
            loom_quad(20., y + 5., 20., 20., 0., 0., 0., 0., 0xff0000ff, 0., 0);
            loom_group_next();
            loom_quad(20., y + 5., 20., 10., 0., 0., 0., 0., 0xffffffff, 0., 0);
            loom_group_end(0, 1.);
        };
        for (y, by, records, moves) in [(50., 20., true, true), (50., 140., true, false), (170., -20., false, false)] {
            reset();
            let (mut row_at, mut number) = (LoomStretch::default(), 0);
            frame(|| {
                loom_record_begin_uncut();
                grouped(y);
                row_at = loom_record_end();
                number = loom_replay_number();
            });
            assert_eq!(row_at.whole, records, "{y}");
            frame(|| assert_eq!(records && loom_replay_across(number, row_at.start, row_at.end, 0., by).whole, moves, "{y} by {by}"));
        }
        reset();
    }

    #[test]
    fn a_row_in_a_full_frame_is_not_whole() {
        reset();
        frame(|| {
            assert!(!recorded(|| (0..=crate::desktop::stage::MAX_ITEMS).for_each(|_| row(50.))).whole);
        });
        reset();
    }

    #[test]
    fn a_row_with_a_shape_past_the_window_is_cut() {
        reset();
        let row = |shape: &dyn Fn()| {
            recorded(|| {
                loom_quad(10., 160., 100., 30., 0., 0., 0., 0., 0x3390ecff, 0., 0);
                shape();
            })
        };
        frame(|| assert!(!row(&|| {}).cut));
        frame(|| assert!(row(&|| loom_quad(10., 205., 30., 12., 0., 0., 0., 0., 0xff0000ff, 0., 0)).cut));
        frame(|| assert!(row(&|| {
            loom_gradient_stop(0., 0xff0000ff);
            loom_gradient_stop(1., 0x0000ffff);
            loom_conic(10., 205., 30., 12., LoomConic::default());
        }).cut));
        frame(|| assert!(row(&|| assert!(!loom_group_begin(10., 205., 30., 12., true))).cut));
        frame(|| assert!(row(&|| loom_specks((&[LoomSpeck { x: 20., y: 220., w: 4., h: 4., color: 0xff0000ff }][..]).into())).cut));
        reset();
    }

    #[test]
    fn a_group_cut_by_the_window_is_cut() {
        let grouped = |y: f32| {
            recorded(|| {
                assert!(loom_group_begin(10., y, 60., 40., true));
                loom_quad(20., y + 5., 20., 20., 0., 0., 0., 0., 0xff0000ff, 0., 0);
                loom_group_next();
                loom_quad(20., y + 5., 20., 10., 0., 0., 0., 0., 0xffffffff, 0., 0);
                loom_group_end(0, 1.);
            })
        };
        reset();
        frame(|| assert!(!grouped(50.).cut));
        frame(|| assert!(grouped(170.).cut));
        reset();
    }

    #[test]
    fn a_row_moved_across_the_edge_is_painted_again() {
        reset();
        let (mut row_at, mut number) = (LoomStretch::default(), 0);
        frame(|| {
            row_at = recorded(|| row(50.));
            number = loom_replay_number();
        });
        let scene = frame(|| assert!(!loom_replay(number, row_at.start, row_at.end, 0., -60.).whole));
        assert_eq!(scene.items().len(), 1);
        reset();
    }

    #[test]
    fn a_fade_that_takes_the_color_behind_the_row_is_not_whole() {
        let faded = || {
            assert!(loom_fade_begin());
            loom_quad(20., 50., 20., 20., 0., 0., 0., 0., 0xff0000ff, 0., 0);
            loom_quad(30., 60., 20., 20., 0., 0., 0., 0., 0xff0000ff, 0., 0);
            assert!(loom_fade_end(0.5));
        };
        reset();
        frame(|| assert!(!recorded(faded).whole));
        frame(|| {
            assert!(recorded(|| {
                loom_quad(10., 40., 100., 60., 0., 0., 0., 0., 0x203040ff, 0., 0);
                faded();
            }).whole);
        });
        reset();
    }

    #[test]
    fn a_row_with_a_picture_of_a_zooming_text_is_painted_again() {
        let _guard = exclusive();
        let kept = |effects: bool, open: fn(), close: fn()| {
            reset();
            text::reset();
            text::tests::install_bundled();
            set_window_effects(effects);
            text::loom_text_begin();
            text::loom_text_span(c"o".into(), c"IBM Plex Sans".into(), 14., 400., 0, 0xff, 0., 0.);
            text::loom_text_line(0, u32::MAX, false, 0, 0);
            let id = text::loom_text_end();
            [0.9, 0.95, 0.95, 0.95, 1.].map(|scale| {
                let mut row_at = LoomStretch::default();
                frame(|| row_at = recorded(|| {
                    loom_quad(60., 60., 80., 80., 0., 0., 0., 0., 0x203040ff, 0., 0);
                    loom_quad(60., 60., 40., 80., 0., 0., 0., 0., 0x304050ff, 0., 0);
                    open();
                    loom_quad(80., 80., 40., 40., 0., 0., 0., 0., 0x3390ecff, 0., 0);
                    loom_text_paint(id, 0, 96., 104., scale, 1., false, 0);
                    close();
                }));
                row_at.whole
            })
        };
        let cut = || loom_round_end(80., 80., 40., 40., 12., 12., 12., 12., true);
        assert_eq!(kept(false, || assert!(loom_fade_begin()), || assert!(loom_fade_end(0.5))), [false, false, true, true, true]);
        assert_eq!(kept(false, || loom_round_begin(), cut), [false, false, true, true, true]);
        assert_eq!(kept(true, || loom_round_begin(), cut), [true; 5]);
        assert_eq!(kept(false, || {}, || {}), [true; 5]);
        reset();
        text::reset();
    }

    #[test]
    fn a_picture_hidden_by_an_inner_clip_keeps_the_row_whole() {
        reset();
        frame(|| {
            let kept = recorded(|| {
                loom_clip_push(20., 50., 20., 20.);
                loom_quad(100., 50., 20., 20., 0., 0., 0., 0., 0xff0000ff, 0., 0);
                loom_clip_pop();
            });
            assert!(kept.whole && !kept.cut);
        });
        reset();
    }
}
