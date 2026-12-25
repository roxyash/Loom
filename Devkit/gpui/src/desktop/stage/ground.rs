use super::{Scene, Shape, cycle::Still, group, visible_tail};
use crate::desktop::guards::{is_off, on};
use gpui::{AnyElement, App, AppContext, Bounds, Entity, Pixels, Window};
use std::rc::Rc;

const LEAST: usize = 48;

pub struct Ground {
    still: Entity<Still>,
    count: usize,
}

impl Ground {
    pub fn under(scene: &Scene, same: usize, now: Option<&Rc<Self>>, scale: f32, cx: &mut App) -> Option<Rc<Self>> {
        if let Some(now) = now.filter(|now| on(120, same >= now.count) && on(137, same < now.count + LEAST)) {
            return Some(Rc::clone(now));
        }
        let frame = scene.frame.as_deref()?;
        let (count, start) = (scene.plain_start(same), frame.items.len() - visible_tail(&frame.items, frame.viewport, scale).len());
        if count < start + if is_off(134) { 1 } else { LEAST } {
            return None;
        }
        Some(Rc::new(Self { still: cx.new(|_| Still::of(scene.clone(), start..count)), count }))
    }

    pub fn prepaint(&self, bounds: Bounds<Pixels>, window: &mut Window, cx: &mut App) -> AnyElement {
        Still::prepaint(&self.still, bounds, window, cx)
    }

    pub fn paint(&self, scene: &Scene, mut still: AnyElement, window: &mut Window, cx: &mut App) {
        scene.show_cursor(window);
        if !is_off(135) {
            group::begin_frame();
        }
        still.paint(window, cx);
        scene.paint_items(self.count..scene.items().len(), window, cx);
    }
}

impl Scene {
    pub(super) fn plain_start(&self, same: usize) -> usize {
        let is_plain = |shape: &Shape| matches!(shape, Shape::Quad(..) | Shape::Image(_) | Shape::Text(..) | Shape::Shadow(..) | Shape::Path(..));
        self.items().iter().take(same).take_while(|item| is_off(119) || is_plain(&item.shape)).count()
    }

    pub fn same_start(&self, other: &Self) -> usize {
        let (Some(a), Some(b)) = (&self.frame, &other.frame) else { return 0 };
        if !on(118, a.stops == b.stops) || !on(133, a.cycles.is_empty() && b.cycles.is_empty()) {
            return 0;
        }
        let known = if on(116, a.number == b.number.wrapping_add(1)) { a.known.as_slice() } else { &[] };
        let (mut known, mut at) = (known.iter().peekable(), 0);
        while at < a.items.len().min(b.items.len()) {
            if let Some((_, end)) = known.next_if(|(start, end)| *start as usize == at && on(117, a.items.get(*end as usize - 1) == b.items.get(*end as usize - 1))) {
                at = *end as usize;
            } else if a.items[at] == b.items[at] {
                at += 1;
            } else {
                break;
            }
        }
        at
    }

    pub fn is_same(&self, other: &Self, same: usize) -> bool {
        if same > 0 && same == self.items().len() && same == other.items().len() { on(121, self.cursor == other.cursor) } else { same == 0 && self == other }
    }
}
