use super::{Fill, Item, Shape, Stage, Stop, layer::reach, rect, stage, text};
use gpui::{Bounds, Pixels, Point, point, px};
use safer_ffi::prelude::*;
use std::collections::HashMap;

const FAILED: u32 = 0;
const EMPTY: u32 = u32::MAX;
const UNBOUNDED: f32 = 5e5;

struct Kept {
    item: Item,
    drawn: Bounds<Pixels>,
}

struct Recording {
    items: Vec<Kept>,
    stops: Vec<Stop>,
}

#[derive(Default)]
pub(super) struct Recordings {
    open: Option<(usize, usize)>,
    held: HashMap<u32, Recording>,
    last: u32,
}

impl Recordings {
    pub(super) fn begin(&mut self) {
        self.open = None;
    }

    fn keep(&mut self, recording: Recording) -> u32 {
        loop {
            self.last = self.last.wrapping_add(1);
            if self.last != FAILED && self.last != EMPTY && !self.held.contains_key(&self.last) {
                break;
            }
        }
        self.held.insert(self.last, recording);
        self.last
    }
}

fn unbounded() -> Bounds<Pixels> {
    rect(-UNBOUNDED, -UNBOUNDED, 2. * UNBOUNDED, 2. * UNBOUNDED)
}

fn drawn(item: &Item) -> Option<Bounds<Pixels>> {
    match item.shape {
        _ if item.clip != unbounded() => None,
        Shape::Quad(..) | Shape::Shadow(..) => reach(item).map(|reach| reach.drawn),
        Shape::Text(_, _, _, _, _, false, ..) => Some(reach(item).map(|reach| reach.drawn).unwrap_or_default()),
        _ => None,
    }
}

fn moved(shape: &Shape, by: Point<Pixels>, first_stop: u32) -> Option<Shape> {
    Some(match shape {
        Shape::Quad(bounds, radii, fill, edges, border) => {
            let fill = match *fill {
                Fill::Gradient { angle, start, len } => Fill::Gradient { angle, start: start + first_stop, len },
                solid => solid,
            };
            Shape::Quad(*bounds + by, *radii, fill, *edges, *border)
        }
        Shape::Shadow(bounds, radii, shadow) => Shape::Shadow(*bounds + by, *radii, shadow.clone()),
        Shape::Text(id, line, x, baseline, scale, zooms, opacity, ink) => {
            Shape::Text(*id, *line, x + f32::from(by.x), baseline + f32::from(by.y), *scale, *zooms, *opacity, *ink)
        }
        _ => return None,
    })
}

impl Stage {
    fn open_recording(&mut self) -> bool {
        if self.recordings.open.is_some() || self.layers.is_open() || self.layering.is_open() || !self.groups.is_empty() || self.clips.is_empty() {
            return false;
        }
        self.recordings.open = Some((self.frame.items.len(), self.frame.stops.len()));
        self.clips.push(unbounded());
        true
    }

    fn close_recording(&mut self) -> u32 {
        let Some((start, first_stop)) = self.recordings.open.take() else { return FAILED };
        self.clips.pop();
        if start == self.frame.items.len() {
            return EMPTY;
        }
        let recorded = self.frame.items[start..].iter().map(drawn).collect::<Option<Vec<_>>>();
        let Some(areas) = recorded else {
            let clip = self.clips.last().copied().unwrap_or_default();
            for item in &mut self.frame.items[start..] {
                item.clip = item.clip.intersect(&clip);
            }
            return FAILED;
        };
        let stops = self.frame.stops.split_off(first_stop);
        let items = self.frame.items.drain(start..).zip(areas).map(|(mut item, drawn)| {
            if let Shape::Quad(_, _, Fill::Gradient { start, .. }, ..) = &mut item.shape {
                *start -= first_stop as u32;
            }
            Kept { item, drawn }
        });
        let recording = Recording { items: items.collect(), stops };
        let id = self.recordings.keep(recording);
        self.paint_recording(id, Point::default());
        id
    }

    fn paint_recording(&mut self, id: u32, by: Point<Pixels>) -> bool {
        if id == EMPTY {
            return true;
        }
        let Some(recording) = self.recordings.held.get(&id) else { return false };
        let Some(&clip) = self.clips.last() else { return true };
        if clip.is_empty() {
            return true;
        }
        let first_stop = self.frame.stops.len() as u32;
        self.frame.stops.extend_from_slice(&recording.stops);
        let room = super::MAX_ITEMS.saturating_sub(self.frame.items.len());
        let visible = recording.items.iter().filter(|kept| (kept.drawn + by).intersects(&clip));
        self.frame.items.extend(visible.take(room).filter_map(|kept| Some(Item { clip, shape: moved(&kept.item.shape, by, first_stop)?, curve: kept.item.curve })));
        true
    }
}

#[ffi_export]
pub fn loom_recording_begin() -> bool {
    stage(Stage::open_recording)
}

#[ffi_export]
pub fn loom_recording_end() -> u32 {
    stage(Stage::close_recording)
}

#[ffi_export]
pub fn loom_recording_paint(id: u32, dx: f32, dy: f32) -> bool {
    stage(|s| s.paint_recording(id, point(px(text::finite(dx)), px(text::finite(dy)))))
}

#[ffi_export]
pub fn loom_recording_free(id: u32) {
    stage(|s| s.recordings.held.remove(&id));
}

#[cfg(test)]
mod tests {
    use super::*;
    use super::super::{Scene, begin, end, layer::{loom_fade_begin, loom_fade_end}, loom_clip_pop, loom_clip_push, loom_gradient, loom_gradient_stop, loom_path_begin, loom_path_close, loom_path_fill, loom_path_line, loom_path_move, loom_quad, loom_shadow, loom_smooth_corners, loom_text_paint, reset};

    fn frame(draw: impl FnOnce()) -> Scene {
        begin(rect(0., 0., 200., 200.), 1.);
        loom_clip_push(0., 0., 200., 100.);
        draw();
        loom_clip_pop();
        end()
    }

    fn row(x: f32, y: f32) {
        loom_shadow(x, y, 80., 20., 4., 4., 4., 4., 0., 1., 3., 0., false, 0x000000ff);
        loom_quad(x, y, 80., 20., 4., 4., 4., 4., 0xff0000ff, 1., 0x00ff00ff);
        loom_gradient(90.);
        loom_gradient_stop(0., 0xff0000ff);
        loom_gradient_stop(1., 0x0000ffff);
        loom_smooth_corners(true);
        loom_quad(x + 10., y + 5., 20., 10., 0., 0., 0., 0., 0, 0., 0);
    }

    fn recorded(x: f32, y: f32) -> u32 {
        let mut id = FAILED;
        frame(|| {
            assert!(loom_recording_begin());
            row(x, y);
            id = loom_recording_end();
        });
        id
    }

    #[test]
    fn a_moved_recording_is_the_row_drawn_there() {
        reset();
        let id = recorded(5., 10.);
        for (dx, dy) in [(0., 0.), (0., 37.5), (3., -4.), (0., 75.)] {
            let moved = frame(|| {
                row(0., 0.);
                assert!(loom_recording_paint(id, dx, dy));
            });
            let drawn = frame(|| {
                row(0., 0.);
                row(5. + dx, 10. + dy);
            });
            assert_eq!(moved.len(), 6);
            assert!(moved == drawn, "moved by {dx} {dy}");
        }
    }

    #[test]
    fn a_recording_is_whole_where_it_was_recorded_out_of_sight() {
        reset();
        let id = recorded(5., 300.);
        assert_ne!(id, FAILED);
        assert_eq!(frame(|| assert!(loom_recording_paint(id, 0., 0.))).len(), 0);
        assert!(frame(|| assert!(loom_recording_paint(id, 0., -290.))) == frame(|| row(5., 10.)));
    }

    #[test]
    fn what_cannot_move_is_drawn_once_and_not_kept() {
        let triangle = || {
            loom_path_begin();
            loom_path_move(1., 1.);
            loom_path_line(20., 1.);
            loom_path_line(20., 20.);
            loom_path_close();
            loom_path_fill(0xff0000ff, false);
        };
        reset();
        let drawn = frame(|| {
            assert!(loom_recording_begin());
            triangle();
            assert_eq!(loom_recording_end(), FAILED);
        });
        assert!(drawn == frame(triangle));
        assert!(stage(|s| s.recordings.held.is_empty()));
    }

    #[test]
    fn a_growing_text_is_not_kept() {
        reset();
        for (scale, kept) in [(1.2, false), (1.3, false), (1.3, true)] {
            frame(|| {
                assert!(loom_recording_begin());
                loom_text_paint(1, 0, 10., 10., scale, 1., false, 0xff);
                assert_eq!(loom_recording_end() != FAILED, kept, "{scale}");
            });
        }
    }

    #[test]
    fn nothing_is_recorded_inside_a_group_or_another_recording() {
        reset();
        frame(|| {
            if loom_fade_begin() {
                assert!(!loom_recording_begin());
                loom_fade_end(1.);
            }
            assert!(loom_recording_begin());
            assert!(!loom_recording_begin());
            assert_eq!(loom_recording_end(), EMPTY);
            assert!(loom_recording_paint(EMPTY, 0., 0.));
        });
    }

    #[test]
    fn a_freed_recording_is_gone() {
        reset();
        let id = recorded(5., 10.);
        loom_recording_free(id);
        assert_eq!(frame(|| assert!(!loom_recording_paint(id, 0., 0.))).len(), 0);
        assert!(stage(|s| s.recordings.held.is_empty()));
    }
}
