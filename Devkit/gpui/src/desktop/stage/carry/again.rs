use super::{Carry, LoomPart, Mark, Part, shapes::{Sides, carried_shape}};
use crate::desktop::{media::LoomPhoto, stage::{CornerCurve, Fill, Frame, Item, Shape, stage}};
use safer_ffi::prelude::*;
use std::{iter::successors, mem::take, rc::Rc};

const NONE: u32 = u32::MAX;

#[derive(Clone, Copy)]
struct Own {
    first: u32,
    last: u32,
    is_mixed: bool,
}

pub(super) struct Old {
    frame: Rc<Frame>,
    parts: Vec<Part>,
    notes: Carry,
    shapes: Vec<(u32, u32, Option<LoomPhoto>)>,
    owns: Vec<Own>,
}

impl Old {
    fn item(&self, at: u32) -> Option<&Item> {
        let items = &self.frame.items;
        (at as usize).checked_sub(items.len()).map_or_else(|| items.get(at as usize), |aside| self.notes.asides.get(aside)?.item.as_ref())
    }

    fn sort(&mut self) {
        let Self { frame, parts, notes, shapes, owns } = self;
        owns.resize(parts.len(), Own { first: NONE, last: NONE, is_mixed: false });
        for (own, _) in owns.iter_mut().zip(parts.iter()).filter(|(_, part)| part.place.is_live) {
            own.is_mixed = true;
        }
        for late in &notes.late {
            owns[late.part].is_mixed = true;
        }
        let mut holds = vec![false; parts.len()];
        let mut give = |at: usize, part: Option<usize>, cut: Option<usize>, photo: Option<LoomPhoto>| {
            let Some(part) = part else { return };
            let own = &mut owns[part];
            own.is_mixed |= holds[part] || cut.is_some_and(|cut| notes.cuts[cut].part == Some(part));
            let shape = shapes.len() as u32;
            shapes.push((at as u32, NONE, photo));
            match own.last {
                NONE => own.first = shape,
                last => shapes[last as usize].1 = shape,
            }
            own.last = shape;
            for above in successors(parts[part].parent, |&above| parts[above].parent) {
                if std::mem::replace(&mut holds[above], true) {
                    break;
                }
            }
        };
        let count = frame.items.len();
        let (mut asides, mut marks, mut photos) = (notes.asides.iter().enumerate().peekable(), notes.marks.iter().peekable(), notes.photos.iter().peekable());
        let mut mark = Mark::default();
        for index in 0..=count {
            while let Some((at, aside)) = asides.next_if(|(_, aside)| aside.first <= index || index == count) {
                give(count + at, aside.part, aside.cut, aside.photo);
            }
            if index == count {
                break;
            }
            while let Some(next) = marks.next_if(|mark| mark.first <= index) {
                mark = *next;
            }
            give(index, mark.part, mark.cut, photos.next_if(|photo| photo.item as usize == index).copied());
        }
    }

    fn shapes(&self, part: u32, then: &Sides, into: &mut Vec<(Shape, CornerCurve, Option<LoomPhoto>)>) -> Option<()> {
        let (own, now) = (self.owns.get(part as usize)?, &self.parts.get(part as usize)?.spot.sides);
        if own.is_mixed {
            return None;
        }
        for (at, _, photo) in successors(self.shapes.get(own.first as usize), |(_, next, _)| self.shapes.get(*next as usize)) {
            let item = self.item(*at)?;
            if !matches!(item.shape, Shape::Quad(_, _, Fill::Solid(_), _, _) | Shape::Text(..) | Shape::Image(_)) {
                return None;
            }
            into.push((carried_shape(&item.shape, now, then)?, item.curve, *photo));
        }
        Some(())
    }
}

impl Carry {
    pub(super) fn set_old(&mut self) {
        self.old = None;
        if self.is_placed && let Some(frame) = self.kept.take() {
            let notes = Carry { cuts: take(&mut self.cuts), marks: take(&mut self.marks), asides: take(&mut self.asides), photos: take(&mut self.photos), late: take(&mut self.late), ..Carry::default() };
            self.old = Some(Box::new(Old { frame, parts: Vec::new(), notes, shapes: Vec::new(), owns: Vec::new() }));
        }
    }

    pub(super) fn set_old_parts(&mut self) {
        if let Some(old) = &mut self.old {
            old.parts = take(&mut self.parts);
        }
    }
}

#[ffi_export]
pub fn loom_carry_recall() -> bool {
    stage(|s| {
        let is_known = s.carry.old.as_ref().is_some_and(|old| !old.parts.is_empty());
        if let Some(old) = s.carry.old.as_mut().filter(|_| is_known) {
            old.sort();
        }
        is_known
    })
}

#[ffi_export]
pub fn loom_carry_find(part: u32, place: LoomPart) -> i32 {
    let found = stage(|s| {
        let mut found = take(&mut s.carry.found);
        found.clear();
        let then = [place.x, place.y, place.x + place.width, place.y + place.height];
        s.carry.old.as_ref()?.shapes(part, &then, &mut found)?;
        Some(found)
    });
    let Some(mut found) = found else { return -1 };
    for (shape, _, photo) in &mut found {
        if let Shape::Image(draw) = shape {
            let drawn = photo.and_then(|photo| photo.drawn(0., draw.image.size.width.into(), draw.image.size.height.into()));
            let Some(data) = drawn else { return -1 };
            draw.data = data;
        }
    }
    let count = found.len() as i32;
    stage(|s| s.carry.found = found);
    count
}

#[ffi_export]
pub fn loom_carry_lay() {
    stage(|s| {
        let mut found = take(&mut s.carry.found);
        for (shape, curve, photo) in found.drain(..) {
            let bounds = match &shape {
                Shape::Quad(bounds, ..) => Some(*bounds),
                Shape::Image(draw) => Some(draw.bounds),
                _ => None,
            };
            if let Some(photo) = photo {
                s.carry.photo(photo);
            }
            s.curve = curve;
            s.push(bounds, shape);
        }
        s.carry.found = found;
    });
}
