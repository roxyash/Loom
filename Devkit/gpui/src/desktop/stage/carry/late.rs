use super::{Aside, Late, Live};
use crate::desktop::stage::{Frame, Stage, Stop, replay};
use gpui::{Bounds, Pixels};
use std::mem::{replace, take};

pub(super) struct Outer {
    asides: Vec<Aside>,
    clips: Vec<Bounds<Pixels>>,
    frame: Frame,
}

pub(super) struct Held {
    at: usize,
    late: Late,
    lates: usize,
    curves: usize,
    outer: Outer,
}

impl Stage {
    pub(super) fn resume(&mut self, part: usize) -> Option<Held> {
        let carry = &mut self.carry;
        let at = carry.late.iter().position(|late| late.part == part)?;
        let (whole, clip) = (carry.kept.as_ref()?, carry.late[at].clip?);
        let late = carry.late.remove(at);
        let stops = if carry.stops.is_empty() { whole.stops.clone() } else { take(&mut carry.stops) };
        carry.parts[part].spot.inside = true;
        carry.resumed = Some(part);
        carry.open_parts.extend(carry.parts[part].parent);
        carry.open_cuts.extend(late.cut);
        let (lates, curves) = (carry.late.len(), carry.ends.len());
        let outer = self.open_late(clip, stops, Vec::new());
        Some(Held { at, late, lates, curves, outer })
    }

    fn open_late(&mut self, clip: Bounds<Pixels>, stops: Vec<Stop>, asides: Vec<Aside>) -> Outer {
        let frame = Frame { viewport: self.carry.view, stops, ..Frame::default() };
        (self.carry.is_open, self.carry.is_late) = (true, true);
        Outer { asides: replace(&mut self.carry.asides, asides), clips: replace(&mut self.clips, vec![clip]), frame: replace(&mut self.frame, frame) }
    }

    pub(super) fn revive(&mut self, live: usize) -> Option<(usize, Outer)> {
        let carry = &mut self.carry;
        let Live { part, clip, shapes } = &mut carry.lives[live];
        shapes.clear();
        let (part, clip) = (*part, *clip);
        if carry.kept.is_none() || !carry.spots[part].visited {
            return None;
        }
        let shapes = take(shapes);
        Some((part, self.open_late(clip, Vec::new(), shapes)))
    }

    pub(super) fn renew(&mut self, live: usize, Outer { asides, clips, frame }: Outer) {
        let carry = &mut self.carry;
        let painted = replace(&mut self.frame, frame);
        self.clips = clips;
        let shapes = replace(&mut carry.asides, asides);
        let is_whole = carry.is_open && !self.replay.is_lost() && carry.notes.is_empty() && painted.items.is_empty() && painted.stops.is_empty();
        if !(is_whole && shapes.iter().flat_map(|shape| &shape.item).all(replay::moves)) {
            carry.lose();
        }
        carry.lives[live].shapes = shapes;
        (carry.is_open, carry.is_late) = (false, false);
    }

    pub(super) fn join(&mut self, held: Held) {
        let Held { at, late: Late { first, seat, .. }, lates, curves, outer: Outer { mut asides, clips, frame } } = held;
        let carry = &mut self.carry;
        carry.stops = replace(&mut self.frame, frame).stops;
        self.clips = clips;
        let is_whole = carry.is_open && !self.replay.is_lost() && carry.ends.len() == curves;
        if !(is_whole && carry.build_parts()) {
            carry.lose();
        }
        let (count, nested) = (carry.asides.len(), carry.late.split_off(lates));
        carry.late[at..].iter_mut().for_each(|late| late.seat += count);
        drop(carry.late.splice(at..at, nested.into_iter().map(|late| Late { first, seat: late.seat + seat, ..late })));
        drop(asides.splice(seat..seat, carry.asides.drain(..).map(|aside| Aside { first, ..aside })));
        carry.asides = asides;
        (carry.is_open, carry.is_late, carry.resumed) = (false, false, None);
        carry.open_parts.clear();
        carry.open_cuts.clear();
    }
}
