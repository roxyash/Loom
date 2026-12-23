use super::{Fill, Item, STAGE, Shape, Stage, stage};
use crate::desktop::media::{self, Draw, Source};
use gpui::{Bounds, CornerCurve, Corners, ImageId, Pixels, Point, point, px, size};
use safer_ffi::prelude::*;
use std::{cell::Cell, collections::HashMap};

const MAX_RECORDS: usize = 4096;
const MAX_RECORDED_ITEMS: usize = 64;
const EVERYWHERE: f32 = 1e7;

thread_local! {
    static LAST_ID: Cell<u64> = const { Cell::new(0) };
}

enum Drawing {
    Shape(Shape),
    Picture { source: Source, image: ImageId, bounds: Bounds<Pixels>, whole: Bounds<Pixels>, radii: Corners<Pixels> },
}

struct Recorded {
    clip: Option<Bounds<Pixels>>,
    drawing: Drawing,
    curve: CornerCurve,
}

struct Open {
    start: usize,
    clips: usize,
    sources: Vec<(usize, Source)>,
}

#[derive(Default)]
pub(super) struct Records {
    open: Option<Open>,
    kept: HashMap<u64, Vec<Recorded>>,
}

impl Records {
    pub(super) fn begin(&mut self) {
        self.open = None;
    }

    pub(super) fn note(&mut self, index: usize, source: Source) {
        if let Some(open) = &mut self.open {
            open.sources.push((index, source));
        }
    }
}

fn everywhere() -> Bounds<Pixels> {
    Bounds::new(point(px(-EVERYWHERE), px(-EVERYWHERE)), size(px(2. * EVERYWHERE), px(2. * EVERYWHERE)))
}

#[derive(Clone, Copy)]
struct Shift {
    x: f64,
    y: f64,
}

impl Shift {
    fn point(self, at: Point<Pixels>) -> Point<Pixels> {
        point(px((f64::from(f32::from(at.x)) + self.x) as f32), px((f64::from(f32::from(at.y)) + self.y) as f32))
    }

    fn bounds(self, bounds: Bounds<Pixels>) -> Bounds<Pixels> {
        Bounds::new(self.point(bounds.origin), bounds.size)
    }

    fn shape(self, shape: &Shape) -> Option<Shape> {
        match *shape {
            Shape::Quad(bounds, radii, fill @ Fill::Solid(_), edges, border) => Some(Shape::Quad(self.bounds(bounds), radii, fill, edges, border)),
            Shape::Text(id, line, x, baseline, scale, false, opacity, ink) => {
                let at = self.point(point(px(x), px(baseline)));
                Some(Shape::Text(id, line, at.x.into(), at.y.into(), scale, false, opacity, ink))
            }
            _ => None,
        }
    }
}

fn is_hidden(items: &[Item], sources: &[(usize, Source)], index: usize) -> bool {
    let Item { shape: Shape::Quad(bounds, ..), clip, .. } = &items[index] else { return false };
    sources.iter().any(|&(above, source)| {
        above > index
            && items[above].clip == *clip
            && matches!(&items[above].shape, Shape::Image(draw) if draw.bounds == *bounds
                && bounds.is_contained_within(&draw.image)
                && draw.radii == Corners::default()
                && media::is_opaque(source, draw.data.id))
    })
}

fn recorded(items: Vec<Item>, sources: &[(usize, Source)]) -> Option<Vec<Recorded>> {
    let hidden: Vec<bool> = (0..items.len()).map(|index| is_hidden(&items, sources, index)).collect();
    let mut sources = sources.iter();
    items
        .into_iter()
        .enumerate()
        .filter(|(index, _)| !hidden[*index])
        .map(|(index, Item { clip, shape, curve })| {
            let drawing = match shape {
                Shape::Image(draw) => {
                    let &(_, source) = sources.find(|(at, _)| *at == index)?;
                    Drawing::Picture { source, image: draw.data.id, bounds: draw.bounds, whole: draw.image, radii: draw.radii }
                }
                Shape::Quad(_, _, Fill::Solid(_), ..) | Shape::Text(_, _, _, _, _, false, ..) => Drawing::Shape(shape),
                _ => return None,
            };
            Some(Recorded { clip: (clip != everywhere()).then_some(clip), drawing, curve })
        })
        .collect()
}

impl Stage {
    fn replay(&mut self, record: &[Recorded], shift: Shift) -> bool {
        let Some(&current) = self.clips.last() else { return false };
        let start = self.frame.items.len();
        for item in record {
            let (shape, bounds) = match &item.drawing {
                Drawing::Picture { source, image, bounds, whole, radii } => {
                    let Some(data) = media::still(*source).filter(|data| data.id == *image) else {
                        self.frame.items.truncate(start);
                        return false;
                    };
                    let bounds = shift.bounds(*bounds);
                    (Some(Shape::Image(Draw { bounds, image: shift.bounds(*whole), radii: *radii, data })), Some(bounds))
                }
                Drawing::Shape(shape) => {
                    let shape = shift.shape(shape);
                    let bounds = match &shape {
                        Some(Shape::Quad(bounds, ..)) => Some(*bounds),
                        _ => None,
                    };
                    (shape, bounds)
                }
            };
            let clip = item.clip.map_or(current, |clip| current.intersect(&shift.bounds(clip)));
            self.clips.push(clip);
            if let (Some(shape), Some(clip)) = (shape, self.visible_clip(bounds)) {
                self.frame.items.push(Item { clip, shape, curve: item.curve });
            }
            self.clips.pop();
        }
        true
    }
}

#[ffi_export]
pub fn loom_record_begin() -> bool {
    stage(|s| {
        if s.records.open.is_some() || s.records.kept.len() >= MAX_RECORDS {
            return false;
        }
        s.records.open = Some(Open { start: s.frame.items.len(), clips: s.clips.len(), sources: Vec::new() });
        s.clips.push(everywhere());
        true
    })
}

#[ffi_export]
pub fn loom_record_end(x: f64, y: f64, keeps: bool) -> u64 {
    stage(|s| {
        let Some(open) = s.records.open.take() else { return 0 };
        s.clips.truncate(open.clips);
        let items: Vec<Item> = s.frame.items.drain(open.start.min(s.frame.items.len())..).collect();
        let sources: Vec<_> = open.sources.iter().map(|&(index, source)| (index - open.start, source)).collect();
        let Some(record) = recorded(items, &sources).filter(|record| record.len() <= MAX_RECORDED_ITEMS) else { return 0 };
        if !s.replay(&record, Shift { x, y }) {
            return 0;
        }
        if !keeps {
            return u64::MAX;
        }
        let id = LAST_ID.get() + 1;
        LAST_ID.set(id);
        s.records.kept.insert(id, record);
        id
    })
}

#[ffi_export]
pub fn loom_record_paint(id: u64, x: f64, y: f64) -> bool {
    stage(|s| {
        let kept = std::mem::take(&mut s.records.kept);
        let drawn = kept.get(&id).is_some_and(|record| s.replay(record, Shift { x, y }));
        s.records.kept = kept;
        drawn
    })
}

#[ffi_export]
pub fn loom_record_free(id: u64) {
    let _ = STAGE.try_with(|stage| {
        if let Ok(mut s) = stage.try_borrow_mut() {
            s.records.kept.remove(&id);
        }
    });
}

#[ffi_export]
pub fn loom_record_count() -> u32 {
    stage(|s| s.records.kept.len() as u32)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::desktop::{media::tests::exclusive, stage::*};

    fn quad(x: f32, y: f32) {
        loom_quad(x, y, 30., 20., 4., 4., 4., 4., 0x336699ff, 1., 0xffffffff);
    }

    fn scene(draw: impl FnOnce()) -> Scene {
        begin(rect(0., 0., 200., 100.), 1.);
        draw();
        end()
    }

    fn cell(x: f32, y: f32) {
        quad(x, y);
        loom_clip_push(x + 5., y + 5., 10., 10.);
        quad(x + 2., y + 2.);
        loom_clip_pop();
        quad(x + 150., y);
    }

    #[test]
    fn a_kept_cell_paints_what_the_cell_paints_at_its_place() {
        let mut id = 0;
        let made = scene(|| {
            assert!(loom_record_begin());
            assert!(!loom_record_begin());
            cell(0., 0.);
            id = loom_record_end(20., 30., true);
        });
        assert!(made == scene(|| cell(20., 30.)));
        for (x, y) in [(0., 0.), (90., -15.), (180., 95.), (-40., 10.)] {
            let kept = scene(|| {
                loom_clip_push(10., 0., 170., 90.);
                assert!(loom_record_paint(id, x.into(), y.into()));
            });
            let painted = scene(|| {
                loom_clip_push(10., 0., 170., 90.);
                cell(x, y);
            });
            assert!(kept == painted, "at {x}, {y}");
        }
        loom_record_free(id);
        scene(|| assert!(!loom_record_paint(id, 0., 0.)));
    }

    #[test]
    fn shapes_that_cannot_move_are_left_to_the_caller() {
        let made = scene(|| {
            assert!(loom_record_begin());
            quad(0., 0.);
            loom_shadow(0., 0., 9., 9., 0., 0., 0., 0., 0., 0., 4., 0., false, 0xff);
            assert_eq!(loom_record_end(0., 0., true), 0);
        });
        assert_eq!(made.len(), 0);
    }

    #[test]
    fn a_color_under_an_opaque_picture_is_not_painted() {
        let _guard = exclusive();
        media::reset();
        let id = media::loom_image_create();
        for (alpha, x, radius, left) in [(255, 0., 0., 1), (254, 0., 0., 2), (255, 1., 0., 2), (255, 0., 3., 2)] {
            assert!(media::loom_image_push(id, 1, 1, Some([1, 2, 3, alpha].as_slice().into())));
            let made = scene(|| {
                assert!(loom_record_begin());
                loom_quad(0., 0., 9., 9., 0., 0., 0., 0., 0x336699ff, 0., 0);
                assert!(media::loom_image_paint(id, 0., x, 0., 9., 9., 0., -4., 20., 20., radius, radius, radius, radius, 0, 1.));
                loom_record_free(loom_record_end(3., 4., true));
            });
            assert_eq!(made.len(), left, "alpha {alpha}, x {x}, radius {radius}");
        }
        media::reset();
    }

    #[test]
    fn a_closed_or_changed_picture_is_not_painted_from_a_kept_cell() {
        let _guard = exclusive();
        media::reset();
        let id = media::loom_image_create();
        assert!(media::loom_image_push(id, 1, 1, Some([1, 2, 3, 255].as_slice().into())));
        let paint = || assert!(media::loom_image_paint(id, 0., 0., 0., 9., 9., 0., 0., 9., 9., 0., 0., 0., 0., 0, 1.));
        let mut kept = 0;
        scene(|| {
            assert!(loom_record_begin());
            paint();
            kept = loom_record_end(3., 4., true);
        });
        assert_eq!(scene(|| assert!(loom_record_paint(kept, 0., 0.))).len(), 1);
        assert!(media::loom_image_push(id, 1, 1, Some([4, 5, 6, 255].as_slice().into())));
        assert_eq!(scene(|| assert!(!loom_record_paint(kept, 0., 0.))).len(), 0);
        media::loom_image_close(id);
        scene(|| assert!(!loom_record_paint(kept, 0., 0.)));
        loom_record_free(kept);
        media::reset();
    }
}
