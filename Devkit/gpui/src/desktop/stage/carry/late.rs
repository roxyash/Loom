use super::{Aside, Carried, Carry, Late, Live, LoomLeg, LoomPart, Part, Spot, is_kept};
use crate::desktop::stage::{Frame, Item, Shape, Stage, Stop, replay, stage};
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

pub(super) struct Gap {
    pub(super) part: usize,
    pub(super) at: usize,
    pub(super) clip: Bounds<Pixels>,
}

impl Carried {
    pub(super) fn filled(mut self, paint: extern "C" fn(u32)) -> Option<Self> {
        if self.gaps.is_empty() {
            return Some(self);
        }
        stage(|s| s.layers.begin());
        let mut added = 0;
        for Gap { part, at, clip } in take(&mut self.gaps) {
            let first = at + added;
            let above = self.frame.items.split_off(first);
            let (frame, clips) = stage(|s| (replace(&mut s.frame, take(&mut self.frame)), replace(&mut s.clips, vec![clip])));
            paint(part as u32);
            self.frame = stage(|s| {
                s.clips = clips;
                replace(&mut s.frame, frame)
            });
            let is_still = |item: &Item| is_kept(item) && !matches!(item.shape, Shape::Text(_, _, _, _, _, true, ..));
            let painted = self.frame.items.get(first..).filter(|items| items.iter().all(is_still))?.len();
            for item in self.photos.iter_mut().filter_map(|(item, ..)| item.as_mut()).filter(|item| **item >= first) {
                *item += painted;
            }
            self.frame.items.extend(above);
            added += painted;
        }
        stage(|s| s.carry.kept.is_some() && !s.replay.is_lost()).then_some(self)
    }
}

impl Carry {
    fn spot(&self, part: &Part) -> Spot {
        part.at(&part.parent.map_or_else(|| self.root(), |parent| self.parts[parent].spot), &self.now)
    }

    pub(super) fn land(&mut self, part: usize) {
        let Some(mut landed) = self.parts.get(part).copied() else { return };
        (landed.center.curve, landed.size.curve) = (0, 0);
        if self.late.iter().any(|late| late.part == part) {
            landed.spot = Spot { inside: landed.spot.inside, ..self.spot(&landed) };
        }
        self.parts[part] = landed;
    }

    pub(super) fn repaint(&mut self, part: usize) -> Option<usize> {
        if let Some(late) = self.late.iter_mut().find(|late| late.part == part) {
            late.photo = None;
            self.parts[part].spot.inside = false;
            return Some(part);
        }
        let (first, seat, mut cut) = if let Some(seat) = self.asides.iter().position(|aside| aside.part == Some(part)) {
            (self.asides[seat].first, seat, self.asides[seat].cut)
        } else {
            let mark = self.marks.iter().find(|mark| mark.part == Some(part))?;
            (mark.first, self.asides.partition_point(|aside| aside.first <= mark.first), mark.cut)
        };
        while let Some(own) = cut.map(|cut| &self.cuts[cut]).filter(|cut| cut.part == Some(part)) {
            cut = own.outer;
        }
        let (repainted, old) = (self.parts.len(), *self.parts.get(part).filter(|part| !part.place.is_live)?);
        let fresh = Part { spot: Spot { inside: false, ..self.spot(&old) }, ..old };
        self.parts[part] = Part { place: LoomPart { is_live: true, ..old.place }, center: LoomLeg::default(), size: LoomLeg::default(), ..old };
        self.parts.push(fresh);
        self.entered = self.parts.len();
        let at = self.late.partition_point(|late| (late.first, late.seat) <= (first, seat));
        self.late.insert(at, Late { part: repainted, photo: None, first, seat, cut, clip: Some(self.view) });
        Some(repainted)
    }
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
