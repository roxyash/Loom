use super::{Fill, Frame, Item, MAX_ITEMS, STAGE, Scene, Shape, Stage};
use safer_ffi::prelude::*;
use std::rc::{Rc, Weak};

#[derive_ReprC]
#[repr(C)]
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct LoomStagePlace {
    pub frame: u32,
    pub start: u32,
    pub left: f32,
    pub top: f32,
    pub width: f32,
    pub height: f32,
}

#[derive(Default)]
pub(super) struct Shown {
    frame: u32,
    scene: Weak<Frame>,
}

impl Shown {
    pub(super) fn begin(&mut self) {
        self.frame = self.frame.wrapping_add(1).max(1);
    }

    pub(super) fn end(&mut self, scene: &Scene) {
        self.scene = scene.frame.as_ref().map(Rc::downgrade).unwrap_or_default();
    }
}

pub fn keep(scene: &Scene) {
    STAGE.with_borrow_mut(|s| s.shown.end(scene));
}

fn copied(item: &Item) -> Option<Item> {
    let shape = match &item.shape {
        Shape::Quad(bounds, radii, fill, edges, color) => Shape::Quad(*bounds, *radii, *fill, *edges, *color),
        Shape::Shadow(bounds, radii, shadow) => Shape::Shadow(*bounds, *radii, shadow.clone()),
        Shape::Text(id, line, x, baseline, scale, zooms, opacity, ink) if *scale == 1. => {
            Shape::Text(*id, *line, *x, *baseline, *scale, *zooms, *opacity, *ink)
        }
        _ => return None,
    };
    Some(Item { clip: item.clip, shape, curve: item.curve })
}

impl Stage {
    fn place(&self) -> LoomStagePlace {
        let start = self.frame.items.len();
        match self.clips.last() {
            Some(clip) if self.depth() == 0 && self.layers.is_closed() && start < MAX_ITEMS => LoomStagePlace {
                frame: self.shown.frame,
                start: start as u32,
                left: clip.origin.x.into(),
                top: clip.origin.y.into(),
                width: clip.size.width.into(),
                height: clip.size.height.into(),
            },
            _ => LoomStagePlace::default(),
        }
    }

    fn replay(&mut self, from: LoomStagePlace, count: usize) -> bool {
        let here = self.place();
        let start = from.start as usize;
        if from.frame == 0 || here.frame != from.frame.wrapping_add(1).max(1) || (LoomStagePlace { frame: from.frame, start: from.start, ..here }) != from {
            return false;
        }
        let Some(frame) = self.shown.scene.upgrade() else { return false };
        let Some(items) = start.checked_add(count).and_then(|end| frame.items.get(start..end)) else { return false };
        let (known, stops) = (self.frame.items.len(), self.frame.stops.len());
        if known + count > MAX_ITEMS {
            return false;
        }
        for item in items {
            let Some(mut item) = copied(item) else {
                self.frame.items.truncate(known);
                self.frame.stops.truncate(stops);
                return false;
            };
            if let Shape::Quad(_, _, Fill::Gradient { start, len, .. }, ..) = &mut item.shape {
                let from = *start as usize;
                *start = self.frame.stops.len() as u32;
                self.frame.stops.extend_from_slice(&frame.stops[from..from + usize::from(*len)]);
            }
            self.frame.items.push(item);
        }
        true
    }
}

#[ffi_export]
pub fn loom_stage_place() -> LoomStagePlace {
    STAGE.with_borrow(Stage::place)
}

#[ffi_export]
pub fn loom_stage_replay(from: LoomStagePlace, count: u32) -> bool {
    STAGE.with_borrow_mut(|s| s.replay(from, count as usize))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::desktop::stage::{begin, end, loom_clip_pop, loom_clip_push, loom_gradient, loom_gradient_stop, loom_group_begin, loom_path_begin, loom_path_close, loom_path_fill, loom_path_line, loom_path_move, loom_quad, loom_text_paint, rect, reset};

    fn frame(draw: impl FnOnce()) -> Scene {
        begin(rect(0., 0., 300., 300.), 1.);
        draw();
        end()
    }

    fn row(y: f32) {
        loom_gradient(90.);
        loom_gradient_stop(0., 0xff0000ff);
        loom_gradient_stop(0.5, 0x00ff00ff);
        loom_gradient_stop(1., 0x0000ffff);
        loom_quad(0., y, 40., 40., 20., 20., 20., 20., 0, 0., 0);
        loom_text_paint(7, 0, 50., y + 20., 1., 1., true, 0x000000ff);
    }

    fn lead(count: u32) {
        for i in 0..count {
            loom_gradient(0.);
            loom_gradient_stop(0., i);
            loom_gradient_stop(1., 0xffffffff);
            loom_quad(i as f32, 0., 5., 5., 0., 0., 0., 0., 0, 0., 0);
        }
    }

    #[test]
    fn a_replayed_row_equals_a_drawn_one_after_the_items_before_it_change() {
        reset();
        let mut place = LoomStagePlace::default();
        let first = frame(|| {
            lead(3);
            place = loom_stage_place();
            row(100.);
        });
        assert_eq!(first.len() as u32 - place.start, 2);
        let mut replayed = false;
        let second = frame(|| {
            lead(1);
            let next = loom_stage_place();
            replayed = loom_stage_replay(place, 2);
            place = next;
        });
        assert!(replayed);
        assert!(second == frame(|| { lead(1); row(100.) }));
        drop(first);
    }

    #[test]
    fn a_row_is_not_replayed_from_an_older_frame_or_under_another_clip() {
        reset();
        let mut place = LoomStagePlace::default();
        let _first = frame(|| {
            place = loom_stage_place();
            row(0.);
        });
        let second = frame(|| {
            loom_clip_push(0., 0., 100., 20.);
            assert!(!loom_stage_replay(place, 2));
            loom_clip_pop();
        });
        assert_eq!(second.len(), 0);
        frame(|| assert!(!loom_stage_replay(place, 2)));
    }

    #[test]
    fn a_scene_shown_again_keeps_its_rows() {
        reset();
        let mut place = LoomStagePlace::default();
        let shown = frame(|| row(0.));
        let same = frame(|| {
            place = loom_stage_place();
            row(0.);
        });
        assert!(shown == same);
        drop(same);
        keep(&shown);
        let mut replayed = false;
        assert!(shown == frame(|| replayed = loom_stage_replay(place, 2)));
        assert!(replayed);
    }

    #[test]
    fn a_shape_that_cannot_be_copied_leaves_nothing_behind() {
        reset();
        let mut place = LoomStagePlace::default();
        let _first = frame(|| {
            place = loom_stage_place();
            row(0.);
            loom_path_begin();
            loom_path_move(0., 0.);
            loom_path_line(20., 0.);
            loom_path_line(20., 20.);
            loom_path_close();
            loom_path_fill(0xff, false);
        });
        let second = frame(|| assert!(!loom_stage_replay(place, 3)));
        assert_eq!((second.len(), second.stops().len()), (0, 0));
    }

    #[test]
    fn a_row_inside_a_group_has_no_place() {
        reset();
        crate::desktop::glass::set_window_effects(true);
        frame(|| {
            if loom_group_begin(0., 0., 50., 50., true) {
                assert_eq!(loom_stage_place(), LoomStagePlace::default());
            }
        });
        reset();
    }
}
