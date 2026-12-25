use super::{Fill, Frame, Item, Scene, Shape, Stage, Stop, rect, replay, stage};
use crate::desktop::{media::{self, Draw, Photo}, pointer, window};
use gpui::{Bounds, Corners, Pixels, Point, Size};
use safer_ffi::prelude::*;
use std::{iter::successors, mem::{replace, take}, rc::Rc, sync::Arc};

const STEP: f64 = 1. / 256.;
const EARLY: f64 = 1e-6;

type Sides = [f64; 4];

#[derive(Clone, Copy)]
struct Calls {
    pass: extern "C" fn(f64) -> bool,
    progress: extern "C" fn(u32, f64) -> f64,
    fly: extern "C" fn(),
    paint: extern "C" fn(u32),
}

#[derive_ReprC]
#[repr(C)]
#[derive(Clone, Copy, Debug, Default)]
pub struct LoomLeg {
    pub from_x: f64,
    pub from_y: f64,
    pub to_x: f64,
    pub to_y: f64,
    pub curve: u32,
}

#[derive_ReprC]
#[repr(C)]
#[derive(Clone, Copy, Debug, Default)]
pub struct LoomPart {
    pub x: f64,
    pub y: f64,
    pub width: f64,
    pub height: f64,
    pub margin: f64,
    pub cuts: bool,
    pub snaps: bool,
    pub is_seen: bool,
    pub is_live: bool,
}

impl LoomLeg {
    fn rest(x: f64, y: f64) -> Self {
        Self { to_x: x, to_y: y, ..Self::default() }
    }

    fn at(&self, progress: &[f64]) -> [f64; 2] {
        let to = [self.to_x, self.to_y];
        match (self.curve as usize).checked_sub(1).and_then(|curve| progress.get(curve)) {
            Some(&progress) if progress != 1. => [self.from_x + (to[0] - self.from_x) * progress, self.from_y + (to[1] - self.from_y) * progress],
            _ => to,
        }
    }
}

#[derive(Clone, Copy)]
enum Step {
    Enter(usize, LoomPart),
    Leave,
    Cut(Bounds<Pixels>),
    Uncut,
    Rest,
    Postpone(Option<u32>, Bounds<Pixels>),
    Live(Bounds<Pixels>),
}

#[derive(Clone, Copy)]
struct Note {
    first: usize,
    seat: usize,
    step: Step,
}

struct Flight {
    part: usize,
    center: LoomLeg,
    size: LoomLeg,
}

#[derive(Clone, Copy)]
struct Spot {
    sides: Sides,
    view: Sides,
    visited: bool,
    inside: bool,
}

struct Part {
    parent: Option<usize>,
    place: LoomPart,
    center: LoomLeg,
    size: LoomLeg,
    shift: [f64; 2],
    spot: Spot,
    left: bool,
    first: usize,
    seat: usize,
}

struct Cut {
    outer: Option<usize>,
    part: Option<usize>,
    whole: Bounds<Pixels>,
}

#[derive(Clone, Copy, Default)]
struct Mark {
    first: usize,
    part: Option<usize>,
    cut: Option<usize>,
}

struct Aside {
    first: usize,
    note: usize,
    part: Option<usize>,
    cut: Option<usize>,
    item: Option<Item>,
    photo: Option<Photo>,
}

struct Live {
    part: usize,
    clip: Bounds<Pixels>,
    shapes: Vec<Aside>,
}

struct Outer {
    asides: Vec<Aside>,
    clips: Vec<Bounds<Pixels>>,
    frame: Frame,
}

struct Late {
    part: usize,
    photo: Option<u32>,
    first: usize,
    seat: usize,
    cut: Option<usize>,
    clip: Bounds<Pixels>,
}

struct Held {
    at: usize,
    late: Late,
    lates: usize,
    curves: usize,
    outer: Outer,
}

#[derive(Default)]
pub(super) struct Carry {
    calls: Option<Calls>,
    start: f64,
    until: f64,
    view: Bounds<Pixels>,
    now: Vec<f64>,
    ends: Vec<f64>,
    notes: Vec<Note>,
    flights: Vec<Flight>,
    parts: Vec<Part>,
    cuts: Vec<Cut>,
    marks: Vec<Mark>,
    asides: Vec<Aside>,
    photo: Option<Photo>,
    photos: Vec<(usize, Photo)>,
    stops: Vec<Stop>,
    late: Vec<Late>,
    lives: Vec<Live>,
    resumed: Option<usize>,
    entered: usize,
    latest: Option<usize>,
    open_parts: Vec<usize>,
    open_cuts: Vec<usize>,
    is_open: bool,
    is_late: bool,
    is_placed: bool,
    slides: bool,
    lasts: bool,
    kept: Option<Rc<Frame>>,
    spots: Vec<Spot>,
    clips: Vec<Bounds<Pixels>>,
    sent: Vec<Rc<Frame>>,
}

#[derive(Default)]
pub struct Carried {
    frame: Frame,
    photos: Vec<(Option<usize>, Size<Pixels>, Photo)>,
}

fn touches(a: &Sides, b: &Sides, margin: f64) -> bool {
    a[0] - margin <= b[2] && a[2] + margin >= b[0] && a[1] - margin <= b[3] && a[3] + margin >= b[1]
}

fn sides(bounds: &Bounds<Pixels>) -> Sides {
    [bounds.left(), bounds.top(), bounds.right(), bounds.bottom()].map(|side| f64::from(f32::from(side)))
}

fn area([left, top, right, bottom]: Sides) -> Bounds<Pixels> {
    rect(left as f32, top as f32, (right - left) as f32, (bottom - top) as f32)
}

fn noise(at: f64) -> f64 {
    at.abs().max(1.) * 2e-7
}

fn tidy(length: f64, at: f64) -> f64 {
    let near = (length / STEP).round() * STEP;
    if (near - length).abs() <= noise(at) { near } else { length }
}

fn grows(now: &Sides, then: &Sides) -> bool {
    (0..2).any(|axis| ((now[axis + 2] - now[axis]) - (then[axis + 2] - then[axis])).abs() > 1e-9)
}

fn follow(own: &Sides, now: &Sides, then: &Sides) -> Option<Sides> {
    let reach = |side: usize| own[side % 2].abs().max(own[side % 2 + 2].abs());
    let is_tied = |side: usize| (own[side] - now[side]).abs() <= noise(reach(side));
    let grows = grows(now, then);
    (!grows || (0..4).all(is_tied)).then(|| {
        std::array::from_fn(|side| if grows || is_tied(side) { then[side] } else { then[side % 2] + tidy(own[side] - now[side % 2], reach(side)) })
    })
}

fn fits(radii: &Corners<Pixels>, sides: &Sides) -> bool {
    let [a, b, c, d] = [radii.top_left, radii.top_right, radii.bottom_right, radii.bottom_left].map(|radius| f64::from(f32::from(radius)));
    let (width, height) = (sides[2] - sides[0], sides[3] - sides[1]);
    a.max(d) + b.max(c) < width && a.max(b) + c.max(d) < height
}

fn covering(draw: &Draw, bounds: &Sides) -> Option<Bounds<Pixels>> {
    let image = sides(&draw.image);
    let aspect = (image[2] - image[0]) / (image[3] - image[1]);
    let cover = |[left, top, right, bottom]: Sides| {
        let width = (right - left).max((bottom - top) * aspect);
        let (x, y, height) = ((left + right) / 2., (top + bottom) / 2., width / aspect);
        [x - width / 2., y - height / 2., x + width / 2., y + height / 2.]
    };
    let is_cover = cover(sides(&draw.bounds)).iter().zip(&image).all(|(cover, image)| (cover - image).abs() < STEP);
    is_cover.then(|| area(cover(*bounds)))
}

fn carry(shape: &Shape, is_photo: bool, now: &Sides, then: &Sides) -> Option<Shape> {
    if now == then {
        return still(shape);
    }
    let to = |bounds: &Bounds<Pixels>| follow(&sides(bounds), now, then);
    let grows = grows(now, then);
    let fits = |radii| !grows || fits(radii, now) && fits(radii, then);
    Some(match shape {
        Shape::Quad(bounds, radii, fill, border, ink) if fits(radii) && (!grows || matches!(fill, Fill::Solid(_))) => {
            Shape::Quad(area(to(bounds)?), *radii, *fill, *border, *ink)
        }
        Shape::Shadow(bounds, radii, shadow) if !grows => Shape::Shadow(area(to(bounds)?), *radii, shadow.clone()),
        Shape::Text(id, line, x, baseline, scale, false, opacity, ink) if !grows => {
            let [x, y] = [(*x, 0), (*baseline, 1)].map(|(at, axis)| (then[axis] + tidy(f64::from(at) - now[axis], f64::from(at))) as f32);
            Shape::Text(*id, *line, x, y, *scale, false, *opacity, *ink)
        }
        Shape::Image(draw) if is_photo && fits(&draw.radii) => {
            let bounds = to(&draw.bounds)?;
            let image = if grows { covering(draw, &bounds)? } else { area(to(&draw.image)?) };
            Shape::Image(Draw { bounds: area(bounds), image, radii: draw.radii, opacity: draw.opacity, data: Arc::clone(&draw.data) })
        }
        _ => return None,
    })
}

fn still(shape: &Shape) -> Option<Shape> {
    replay::moved(shape, Point::default(), |start, _| start)
}

impl Part {
    fn flies(&self) -> bool {
        self.center.curve > 0 || self.size.curve > 0
    }

    fn at(&self, parent: &Spot, progress: &[f64]) -> Spot {
        let ([x, y], [width, height]) = (self.center.at(progress), self.size.at(progress));
        let (left, top) = (parent.sides[0] + self.shift[0] + (x - width / 2.), parent.sides[1] + self.shift[1] + (y - height / 2.));
        let sides = [left, top, left + width, top + height];
        let [a, b] = [&parent.view, &sides];
        let view = match self.place.cuts {
            true if touches(a, b, 0.) => [a[0].max(b[0]), a[1].max(b[1]), a[2].min(b[2]), a[3].min(b[3])],
            true => [f64::INFINITY, f64::INFINITY, f64::NEG_INFINITY, f64::NEG_INFINITY],
            false => parent.view,
        };
        Spot { sides, view, visited: parent.inside, inside: parent.inside && !self.place.is_live && touches(&sides, &parent.view, self.place.margin) }
    }
}

impl Carry {
    pub(super) fn begin(&mut self) {
        (self.calls, self.is_open, self.kept, self.photo) = (None, false, None, None);
        self.now.clear();
        self.ends.clear();
        self.notes.clear();
        self.flights.clear();
        self.cuts.clear();
        self.marks.clear();
        self.asides.clear();
        self.photos.clear();
        self.stops.clear();
        self.late.clear();
        self.lives.clear();
        self.open_parts.clear();
        self.open_cuts.clear();
        self.sent.clear();
    }

    pub(super) fn is_open(&self) -> bool {
        self.is_open
    }

    pub(super) fn lose(&mut self) {
        (self.is_open, self.lasts, self.kept) = (false, false, None);
    }

    fn open(&mut self, view: Bounds<Pixels>, calls: Calls, start: f64) {
        (self.calls, self.view, self.start, self.until) = (Some(calls), view, start, f64::INFINITY);
        (self.is_open, self.is_placed, self.slides, self.lasts) = (true, false, false, false);
        self.entered = 0;
        self.parts.clear();
    }

    fn finish(&mut self) -> bool {
        self.parts.clear();
        self.slides = false;
        take(&mut self.lasts)
    }

    fn root(&self) -> Spot {
        Spot { sides: [0.; 4], view: sides(&self.view), visited: true, inside: true }
    }

    fn note(&mut self, first: usize, step: Step) {
        if self.is_open {
            self.notes.push(Note { first, seat: self.asides.len(), step });
        }
    }

    fn note_enter(&mut self, place: LoomPart, first: usize) -> usize {
        let part = self.resumed.take().unwrap_or(self.entered);
        self.entered = self.entered.max(part + 1);
        self.note(first, Step::Enter(part, place));
        part
    }

    pub(super) fn cut(&mut self, whole: Bounds<Pixels>, first: usize) {
        self.note(first, Step::Cut(whole));
    }

    pub(super) fn uncut(&mut self, first: usize) {
        self.note(first, Step::Uncut);
    }

    pub(super) fn copied(&mut self, items: &[Item], first: usize, clip: Bounds<Pixels>) {
        self.note(first, Step::Rest);
        if items.iter().any(|item| matches!(item.shape, Shape::Group(..))) {
            self.lose();
        }
        for (index, item) in (first..).zip(items).filter(|(_, item)| item.clip != clip) {
            self.cut(item.clip, index);
            self.uncut(index + 1);
        }
    }

    pub(super) fn photo(&mut self, photo: Photo) {
        if photo.plays() {
            self.lose();
        }
        self.photo = Some(photo);
    }

    pub(super) fn keep(&mut self, first: usize, item: Item, is_shown: bool) -> Option<Item> {
        let photo = self.photo.take();
        if is_shown && !self.is_late {
            self.photos.extend(photo.map(|photo| (first, photo)));
            return Some(item);
        }
        self.asides.push(Aside { first, note: self.notes.len(), part: None, cut: None, item: Some(item), photo });
        None
    }

    fn live(&mut self, first: usize, clip: Bounds<Pixels>) {
        if self.is_open {
            self.asides.push(Aside { first, note: self.notes.len(), part: None, cut: None, item: None, photo: None });
        }
        self.note(first, Step::Live(clip));
    }

    pub(super) fn close(&mut self, frame: Option<&Rc<Frame>>) {
        if take(&mut self.is_open) {
            self.kept = frame.cloned();
            self.lasts = self.kept.is_some();
        } else if self.calls.is_none() && self.notes.capacity() > 0 {
            *self = Self::default();
        }
    }

    fn place(&mut self) -> bool {
        let (notes, flights) = (take(&mut self.notes), take(&mut self.flights));
        let (open, mut seat, mut flying) = ((self.open_parts.len(), self.open_cuts.len()), 0, flights.iter().peekable());
        let is_whole = notes.iter().enumerate().all(|(index, note)| {
            seat = self.settle_asides(seat, index);
            match note.step {
                Step::Enter(part, place) => self.enter(part, place, note, flying.next_if(|flight| flight.part == part)),
                Step::Leave => {
                    self.open_parts.pop();
                }
                Step::Cut(whole) => {
                    self.cuts.push(Cut { outer: self.open_cuts.last().copied(), part: self.open_parts.last().copied(), whole });
                    self.open_cuts.push(self.cuts.len() - 1);
                }
                Step::Uncut => {
                    self.open_cuts.pop();
                }
                Step::Rest => return self.rests(),
                Step::Postpone(photo, clip) => return self.postpone(photo, note, clip),
                Step::Live(clip) => return self.enliven(clip),
            }
            self.mark(note.first);
            true
        });
        self.settle_asides(seat, notes.len());
        let is_whole = is_whole && flying.next().is_none() && self.resumed.is_none() && open == (self.open_parts.len(), self.open_cuts.len());
        (self.notes, self.flights) = (notes, flights);
        self.notes.clear();
        self.flights.clear();
        is_whole && self.asides.iter().flat_map(|aside| &aside.item).all(replay::moves)
    }

    fn rests(&self) -> bool {
        successors(self.open_parts.last().copied(), |&part| self.parts[part].parent).all(|part| !self.parts[part].flies())
    }

    fn settle_asides(&mut self, from: usize, note: usize) -> usize {
        let (part, cut) = (self.open_parts.last().copied(), self.open_cuts.last().copied());
        let settled = self.asides[from..].iter_mut().take_while(|aside| aside.note <= note);
        from + settled.map(|aside| (aside.part, aside.cut) = (part, cut)).count()
    }

    fn enter(&mut self, part: usize, place: LoomPart, note: &Note, flight: Option<&Flight>) {
        let (Note { first, seat, .. }, parent) = (*note, self.open_parts.last().copied());
        self.open_parts.push(part);
        self.latest = Some(part);
        if let Some(known) = self.parts.get_mut(part) {
            (known.first, known.seat) = (first, seat);
            return;
        }
        let from = parent.map_or_else(|| self.root(), |parent| self.parts[parent].spot);
        let (center, size) = flight.map_or_else(Default::default, |flight| (flight.center, flight.size));
        let size = if size.curve > 0 { size } else { LoomLeg::rest(place.width, place.height) };
        let mut part = Part { parent, place, center, size, shift: [0.; 2], spot: from, left: false, first, seat };
        let [left, top, ..] = part.at(&from, &self.now).sides;
        part.shift = [place.x - left, place.y - top];
        part.spot = Spot { inside: place.is_seen, ..part.at(&from, &self.now) };
        self.parts.push(part);
    }

    fn mark(&mut self, first: usize) {
        if self.is_late {
            return;
        }
        let mark = Mark { first, part: self.open_parts.last().copied(), cut: self.open_cuts.last().copied() };
        match self.marks.last_mut().filter(|mark| mark.first == first) {
            Some(last) => *last = mark,
            None => self.marks.push(mark),
        }
    }

    fn postpone(&mut self, photo: Option<u32>, note: &Note, clip: Bounds<Pixels>) -> bool {
        let Some(&part) = self.open_parts.last() else { return false };
        let (known, Note { first, seat, .. }) = (&self.parts[part], *note);
        let is_alone = self.latest == Some(part) && known.first == first && known.seat == seat;
        self.late.push(Late { part, photo, first, seat, cut: self.open_cuts.last().copied(), clip });
        photo.is_none() || is_alone
    }

    fn enliven(&mut self, clip: Bounds<Pixels>) -> bool {
        let Some(&part) = self.open_parts.last() else { return false };
        self.lives.push(Live { part, clip, shapes: Vec::new() });
        true
    }

    fn settle(&mut self) {
        let is_whole = self.kept.as_ref().is_some_and(|whole| whole.items.iter().all(replay::moves));
        if !(is_whole && self.place() && !self.ends.is_empty()) {
            self.lose();
        }
        self.is_placed = true;
    }

    fn slide(&mut self, part: usize, by: f64) -> bool {
        self.slides = true;
        self.parts.get_mut(part).map(|part| part.shift[1] += by).is_some()
    }

    fn follow(&mut self, progress: &[f64]) -> Option<Option<usize>> {
        while let Some(part) = self.parts.get(self.spots.len()) {
            let spot = part.at(&part.parent.map_or_else(|| self.root(), |parent| self.spots[parent]), progress);
            if spot.inside && !part.spot.inside {
                return Some(Some(self.spots.len()));
            }
            let returns = part.left && spot.visited && part.flies();
            if returns || spot.inside && part.place.snaps && spot.sides != part.spot.sides {
                return None;
            }
            self.spots.push(spot);
        }
        Some(self.late.iter().find(|late| self.spots[late.part].inside && late.photo.is_some_and(media::is_there)).map(|late| late.part))
    }

    fn clips(&self, clips: &mut Vec<Bounds<Pixels>>) -> Option<()> {
        let spots = &self.spots;
        clips.clear();
        for cut in &self.cuts {
            let outer = cut.outer.map_or(self.view, |outer| clips[outer]);
            let whole = match cut.part {
                Some(part) if spots[part].inside && spots[part].sides != self.parts[part].spot.sides => {
                    area(follow(&sides(&cut.whole), &self.parts[part].spot.sides, &spots[part].sides)?)
                }
                _ => cut.whole,
            };
            clips.push(outer.intersect(&whole));
        }
        Some(())
    }

    fn buffer(&mut self) -> Option<Frame> {
        let free = self.sent.iter().position(|frame| Rc::strong_count(frame) == 1)?;
        let mut frame = Rc::into_inner(self.sent.swap_remove(free))?;
        frame.items.clear();
        frame.stops.clear();
        Some(frame)
    }

    fn moved(&mut self) -> Option<Carried> {
        let whole = self.kept.clone()?;
        let mut carried = Carried { frame: self.buffer().unwrap_or_default(), ..Carried::default() };
        let mut clips = take(&mut self.clips);
        self.clips(&mut clips)?;
        let spots = take(&mut self.spots);
        carried.frame.viewport = whole.viewport;
        carried.frame.items.reserve(whole.items.len());
        carried.frame.stops.extend_from_slice(if self.stops.is_empty() { &whole.stops } else { &self.stops });
        let (mut asides, mut marks, mut photos) = (self.asides.iter().peekable(), self.marks.iter().peekable(), self.photos.iter().peekable());
        let mut mark = Mark::default();
        let place = |part: Option<usize>, cut: Option<usize>| {
            let sides = part.map_or(Some(([0.; 4], [0.; 4])), |part| spots[part].inside.then(|| (self.parts[part].spot.sides, spots[part].sides)));
            sides.map(|(now, then)| (now, then, cut.map_or(self.view, |cut| clips[cut])))
        };
        let lay = |carried: &mut Carried, aside: &Aside| match &aside.item {
            Some(item) => carried.add(item, aside.photo, place(aside.part, aside.cut)),
            None => {
                let live = self.lives.iter().find(|live| Some(live.part) == aside.part)?;
                let place = (self.parts[live.part].spot.sides, spots[live.part].sides, aside.cut.map_or(self.view, |cut| clips[cut]));
                live.shapes.iter().try_for_each(|shape| carried.add(shape.item.as_ref()?, shape.photo, Some(place)))
            }
        };
        for (index, item) in whole.items.iter().enumerate() {
            while let Some(aside) = asides.next_if(|aside| aside.first == index) {
                lay(&mut carried, aside)?;
            }
            while let Some(next) = marks.next_if(|mark| mark.first <= index) {
                mark = *next;
            }
            let photo = photos.next_if(|(item, _)| *item == index).map(|(_, photo)| *photo);
            carried.add(item, photo, place(mark.part, mark.cut))?;
        }
        for aside in asides {
            lay(&mut carried, aside)?;
        }
        for (part, spot) in self.parts.iter_mut().zip(&spots) {
            part.left = !spot.visited || part.left && part.flies();
        }
        (self.spots, self.clips, self.slides) = (spots, clips, false);
        Some(carried)
    }
}

impl Carried {
    fn add(&mut self, item: &Item, photo: Option<Photo>, place: Option<(Sides, Sides, Bounds<Pixels>)>) -> Option<()> {
        let Some((now, then, clip)) = place else { return Some(()) };
        if clip != item.clip && matches!(item.shape, Shape::Path(..)) {
            return None;
        }
        let item = Item { clip, shape: carry(&item.shape, photo.is_some(), &now, &then)?, curve: item.curve };
        let is_shown = !clip.is_empty() && !item.is_outside();
        if let (Some(photo), Shape::Image(draw)) = (photo, &item.shape) {
            self.photos.push((is_shown.then_some(self.frame.items.len()), draw.image.size, photo));
        }
        if is_shown {
            self.frame.items.push(item);
        }
        Some(())
    }

    pub fn shown(self) -> Option<Scene> {
        let Self { mut frame, photos } = self;
        for (item, size, photo) in photos {
            let data = photo.drawn(size.width.into(), size.height.into())?;
            if let Some(Shape::Image(draw)) = item.map(|item| &mut frame.items[item].shape) {
                draw.data = data;
            }
        }
        let frame = Rc::new(frame);
        let cursor = stage(|s| {
            s.carry.sent.push(Rc::clone(&frame));
            s.cursor
        });
        Some(Scene { frame: Some(frame), cursor: pointer::show(cursor) })
    }
}

impl Stage {
    fn resume(&mut self, part: usize) -> Option<Held> {
        let carry = &mut self.carry;
        let at = carry.late.iter().position(|late| late.part == part)?;
        let (whole, late) = (carry.kept.as_ref()?, carry.late.remove(at));
        let stops = if carry.stops.is_empty() { whole.stops.clone() } else { take(&mut carry.stops) };
        carry.parts[part].spot.inside = true;
        carry.resumed = Some(part);
        carry.open_parts.extend(carry.parts[part].parent);
        carry.open_cuts.extend(late.cut);
        let (lates, curves) = (carry.late.len(), carry.ends.len());
        let outer = self.enter_late(late.clip, stops, Vec::new());
        Some(Held { at, late, lates, curves, outer })
    }

    fn enter_late(&mut self, clip: Bounds<Pixels>, stops: Vec<Stop>, asides: Vec<Aside>) -> Outer {
        let frame = Frame { viewport: self.carry.view, stops, ..Frame::default() };
        (self.carry.is_open, self.carry.is_late) = (true, true);
        Outer { asides: replace(&mut self.carry.asides, asides), clips: replace(&mut self.clips, vec![clip]), frame: replace(&mut self.frame, frame) }
    }

    fn revive(&mut self, live: usize) -> Option<(usize, Outer)> {
        let carry = &mut self.carry;
        let Live { part, clip, shapes } = &mut carry.lives[live];
        shapes.clear();
        let (part, clip) = (*part, *clip);
        if carry.kept.is_none() || !carry.spots[part].visited {
            return None;
        }
        let shapes = take(shapes);
        Some((part, self.enter_late(clip, Vec::new(), shapes)))
    }

    fn renew(&mut self, live: usize, Outer { asides, clips, frame }: Outer) {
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

    fn settle(&mut self, held: Held) {
        let Held { at, late: Late { first, seat, .. }, lates, curves, outer: Outer { mut asides, clips, frame } } = held;
        let carry = &mut self.carry;
        carry.stops = replace(&mut self.frame, frame).stops;
        self.clips = clips;
        let is_whole = carry.is_open && !self.replay.is_lost() && carry.ends.len() == curves;
        if !(is_whole && carry.place()) {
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

fn place(Calls { fly, .. }: Calls) -> bool {
    if stage(|s| s.carry.kept.is_some() && !s.carry.is_placed) {
        fly();
        stage(|s| s.carry.settle());
    }
    stage(|s| s.carry.kept.is_some())
}

pub fn carried(time: f64) -> Option<Carried> {
    let calls = stage(|s| s.carry.calls.filter(|_| time < s.carry.until - EARLY)).filter(|calls| place(*calls))?;
    let Calls { pass, progress, fly, paint } = calls;
    let (start, ends) = stage(|s| {
        let carry = &mut s.carry;
        carry.spots.clear();
        carry.ends.iter().any(|end| time < end - EARLY).then(|| (carry.start, carry.ends.clone()))
    })?;
    if !pass(time) {
        return None;
    }
    let progress: Vec<f64> = (1..).zip(ends).map(|(curve, end)| if time < end - EARLY { progress(curve, time - start) } else { 1. }).collect();
    while let Some(part) = stage(|s| s.carry.follow(&progress))? {
        let held = stage(|s| s.resume(part))?;
        paint(part as u32);
        fly();
        stage(|s| s.settle(held));
    }
    for live in 0..stage(|s| s.carry.lives.len()) {
        if let Some((part, outer)) = stage(|s| s.revive(live)) {
            paint(part as u32);
            stage(|s| s.renew(live, outer));
        }
    }
    stage(|s| {
        let carried = s.carry.moved();
        if carried.is_none() {
            s.carry.lose();
        }
        carried
    })
}

pub fn awaits(photo: u32) -> bool {
    stage(|s| {
        let Carry { kept, notes, late, .. } = &s.carry;
        let is_noted = |note: &Note| matches!(note.step, Step::Postpone(Some(awaited), _) if awaited == photo);
        kept.is_some() && (notes.iter().any(is_noted) || late.iter().any(|late| late.photo == Some(photo)))
    })
}

#[ffi_export]
pub fn loom_carry_begin(pass: extern "C" fn(f64) -> bool, progress: extern "C" fn(u32, f64) -> f64, fly: extern "C" fn(), paint: extern "C" fn(u32)) {
    stage(|s| {
        let view = s.frame.viewport;
        s.carry.open(view, Calls { pass, progress, fly, paint }, window::staged_at());
    });
}

#[ffi_export]
pub fn loom_carry_fly(part: u32, center: LoomLeg, size: LoomLeg) {
    stage(|s| s.carry.flights.push(Flight { part: part as usize, center, size }));
}

#[ffi_export]
pub fn loom_carry_curve(progress: f64, lasts: f64) -> u32 {
    stage(|s| {
        s.carry.now.push(progress);
        s.carry.ends.push(s.carry.start + lasts);
        s.carry.ends.len() as u32
    })
}

#[ffi_export]
pub fn loom_carry_until(seconds: f64) {
    stage(|s| s.carry.until = s.carry.until.min(s.carry.start + seconds));
}

#[ffi_export]
pub fn loom_carry_slide(part: u32, by: f64) -> bool {
    stage(|s| s.carry.calls).is_some_and(place) && stage(|s| s.carry.slide(part as usize, by))
}

#[ffi_export]
pub fn loom_carry_slides() -> bool {
    stage(|s| s.carry.slides)
}

#[ffi_export]
pub fn loom_carry_finish() -> bool {
    stage(|s| s.carry.finish())
}

#[ffi_export]
pub fn loom_carry_enter(place: LoomPart) -> u32 {
    stage(|s| {
        let first = s.frame.items.len();
        let part = s.carry.note_enter(place, first);
        if place.is_live {
            s.carry.live(first, s.clips.last().copied().unwrap_or_default());
        }
        part as u32
    })
}

#[ffi_export]
pub fn loom_carry_leave() {
    stage(|s| s.carry.note(s.frame.items.len(), Step::Leave));
}

#[ffi_export]
pub fn loom_carry_postpone(photo: u32) {
    stage(|s| {
        let clip = s.clips.last().copied().unwrap_or_default();
        s.carry.note(s.frame.items.len(), Step::Postpone((photo > 0).then_some(photo), clip));
    });
}

#[ffi_export]
pub fn loom_carry_halt() {
    stage(|s| s.carry.lose());
}

#[ffi_export]
pub fn loom_carry_rest() {
    stage(|s| s.carry.note(s.frame.items.len(), Step::Rest));
}

#[ffi_export]
pub fn loom_carry_left(part: u32) -> bool {
    stage(|s| s.carry.parts.get(part as usize).is_some_and(|part| part.left))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::desktop::{
        media::{self, tests::{empty_photo, exclusive, hosted_photo, show_photo}},
        stage::{
            begin, end, layer::{loom_fade_begin, loom_fade_end}, loom_clip_pop, loom_clip_push, loom_gradient, loom_gradient_stop, loom_group_begin, loom_group_end, loom_path_begin,
            loom_path_close, loom_path_fill, loom_path_line, loom_path_move, loom_quad, loom_shadow, loom_text_paint, replay::{LoomStretch, loom_record_begin, loom_record_end, loom_replay, loom_replay_number},
            reset, swap,
        },
    };
    use std::cell::{Cell, RefCell};

    const LASTS: f64 = 0.3;
    const TICK: f64 = 1. / 120.;
    const VIEW: [f64; 2] = [390., 300.];

    thread_local! {
        static STARTS: RefCell<Vec<f64>> = const { RefCell::new(Vec::new()) };
        static PAINTED: RefCell<Option<(Grid, f64)>> = const { RefCell::new(None) };
        static FLYING: RefCell<Vec<(u32, [Track; 2], f64)>> = const { RefCell::new(Vec::new()) };
        static LATE: RefCell<Vec<(u32, usize, bool)>> = const { RefCell::new(Vec::new()) };
        static RESUMES: Cell<bool> = const { Cell::new(false) };
        static IS_LATE: Cell<bool> = const { Cell::new(false) };
        static PHOTO: Cell<u32> = const { Cell::new(0) };
    }

    fn eased(start: f64, time: f64) -> f64 {
        let at = ((time - start) / LASTS).clamp(0., 1.);
        at * at * (3. - 2. * at) + 0.4 * at * (1. - at)
    }

    extern "C" fn pass(_: f64) -> bool {
        true
    }

    extern "C" fn progress(curve: u32, time: f64) -> f64 {
        eased(STARTS.with_borrow(|starts| starts[curve as usize - 1]), time)
    }

    extern "C" fn nothing(part: u32) {
        panic!("part {part} cannot be painted");
    }

    extern "C" fn fly() {
        for (part, [center, size], time) in FLYING.take() {
            let (center, size) = (center.leg(time), size.leg(time));
            if center.curve > 0 || size.curve > 0 {
                loom_carry_fly(part, center, size);
            }
        }
    }

    extern "C" fn late(part: u32) {
        let (_, index, is_photo) = LATE.with_borrow(|late| late.iter().find(|(known, ..)| *known == part).copied()).unwrap();
        RESUMES.set(true);
        IS_LATE.set(true);
        PAINTED.with_borrow(|painted| {
            let (grid, time) = painted.as_ref().unwrap();
            if is_photo { grid.photo(index, *time) } else { grid.piece(index, *time) }
        });
        IS_LATE.set(false);
    }

    fn start(paint: extern "C" fn(u32)) {
        STARTS.take();
        FLYING.take();
        LATE.take();
        loom_carry_begin(pass, progress, fly, paint);
    }

    fn enter(place: LoomPart, legs: [Track; 2], time: f64) -> u32 {
        let part = loom_carry_enter(place);
        if !RESUMES.take() {
            FLYING.with_borrow_mut(|flying| flying.push((part, legs, time)));
        }
        part
    }

    #[derive(Clone, Copy, PartialEq)]
    struct Track {
        from: [f64; 2],
        to: [f64; 2],
        start: Option<f64>,
    }

    impl Track {
        fn still(at: [f64; 2]) -> Self {
            Self { from: at, to: at, start: None }
        }

        fn at(&self, time: f64) -> [f64; 2] {
            match self.start.filter(|start| time < start + LASTS) {
                Some(start) => std::array::from_fn(|axis| self.from[axis] + (self.to[axis] - self.from[axis]) * eased(start, time)),
                None => self.to,
            }
        }

        fn aim(&mut self, to: [f64; 2], time: f64) {
            if self.to != to {
                *self = Self { from: self.at(time), to, start: Some(time) };
            }
        }

        fn leg(&self, time: f64) -> LoomLeg {
            let curve = self.start.filter(|start| time < start + LASTS).map_or(0, |start| {
                let known = STARTS.with_borrow(|starts| starts.iter().position(|known| *known == start));
                known.map_or_else(
                    || {
                        STARTS.with_borrow_mut(|starts| starts.push(start));
                        loom_carry_curve(eased(start, time), start + LASTS)
                    },
                    |known| known as u32 + 1,
                )
            });
            LoomLeg { from_x: self.from[0], from_y: self.from[1], to_x: self.to[0], to_y: self.to[1], curve }
        }
    }

    #[derive(Clone)]
    struct Tile {
        center: Track,
        size: Track,
        badge: Track,
    }

    #[derive(Clone)]
    struct Grid {
        tiles: Vec<Tile>,
        columns: usize,
        offset: f64,
        photos: Vec<u32>,
        carries: bool,
    }

    impl Grid {
        fn places(columns: usize, index: usize) -> ([f64; 2], [f64; 2], [f64; 2]) {
            let side = (VIEW[0] - 2. * (columns as f64 - 1.)) / columns as f64;
            let at = [(index % columns) as f64, (index / columns) as f64].map(|cell| cell * (side + 2.) + side / 2.);
            (at, [side; 2], [side - 16., side - 10.])
        }

        fn new(count: usize, columns: usize, offset: f64) -> Self {
            let tiles = (0..count).map(|index| {
                let (center, size, badge) = Self::places(columns, index);
                Tile { center: Track::still(center), size: Track::still(size), badge: Track::still(badge) }
            });
            Self { tiles: tiles.collect(), columns, offset, photos: Vec::new(), carries: true }
        }

        fn zoom(&mut self, columns: usize, time: f64) {
            self.columns = columns;
            for (index, tile) in self.tiles.iter_mut().enumerate() {
                let (center, size, badge) = Self::places(columns, index);
                tile.center.aim(center, time);
                tile.size.aim(size, time);
                tile.badge.aim(badge, time);
            }
        }

        fn enter(&self, [x, y, width, height]: [f64; 4], legs: [Track; 2], margin: f64, time: f64) -> (u32, bool) {
            let is_near = x - margin <= VIEW[0] && x + width + margin >= 0. && y - margin <= VIEW[1] && y + height + margin >= 0.;
            let is_seen = IS_LATE.get() || is_near;
            let part = if self.carries { enter(LoomPart { x, y, width, height, margin, is_seen, ..LoomPart::default() }, legs, time) } else { 0 };
            (part, is_seen)
        }

        fn leave(&self) {
            if self.carries {
                loom_carry_leave();
            }
        }

        fn postpone(&self, part: u32, index: usize, photo: Option<u32>) {
            if self.carries {
                LATE.with_borrow_mut(|late| late.push((part, index, photo.is_some())));
                loom_carry_postpone(photo.unwrap_or_default());
            }
        }

        fn paint(&self, time: f64) -> Scene {
            begin(rect(0., 0., VIEW[0] as f32, VIEW[1] as f32), 2.);
            if self.carries {
                PAINTED.set(Some((self.clone(), time)));
                start(late);
            }
            loom_quad(0., 0., VIEW[0] as f32, VIEW[1] as f32, 0., 0., 0., 0., 0x101010ff, 0., 0);
            loom_clip_push(0., 0., VIEW[0] as f32, VIEW[1] as f32);
            self.enter([0., -self.offset, 0., 0.], [Track::still([0.; 2]); 2], f64::INFINITY, time);
            (0..self.tiles.len()).for_each(|index| self.piece(index, time));
            self.leave();
            loom_clip_pop();
            end()
        }

        fn piece(&self, index: usize, time: f64) {
            let tile = &self.tiles[index];
            let ([x, y], [width, height]) = (tile.center.at(time), tile.size.at(time));
            let (left, top) = (x - width / 2., y - height / 2. - self.offset);
            let (part, is_seen) = self.enter([left, top, width, height], [tile.center, tile.size], 60., time);
            if is_seen {
                self.tile(index, left, top, [width, height], time);
            } else {
                self.postpone(part, index, None);
            }
            self.leave();
        }

        fn photo(&self, index: usize, time: f64) {
            let (tile, photo) = (&self.tiles[index], self.photos[index % self.photos.len()]);
            let ([x, y], [width, height]) = (tile.center.at(time), tile.size.at(time));
            let (left, top) = (x - width / 2., y - height / 2. - self.offset);
            let half = |size: [f64; 2]| size.map(|side| side / 2.);
            let center = Track { from: half(tile.size.from), to: half(tile.size.to), start: tile.size.start };
            let (part, _) = self.enter([left, top, width, height], [center, tile.size], f64::INFINITY, time);
            if media::is_there(photo) {
                let wide = width.max(height * 1.5);
                let [x, y, w, h] = [left, top, width, height].map(|side| side as f32);
                let [ix, iy, iw, ih] = [left + (width - wide) / 2., top + (height - wide / 1.5) / 2., wide, wide / 1.5].map(|side| side as f32);
                assert!(media::loom_image_paint(photo, time, x, y, w, h, ix, iy, iw, ih, 4., 4., 4., 4., 0, 1., 1.));
            } else {
                self.postpone(part, index, Some(photo));
            }
            self.leave();
        }

        fn tile(&self, index: usize, left: f64, top: f64, [width, height]: [f64; 2], time: f64) {
            let ([x, y, w, h], tile) = ([left, top, width, height].map(|side| side as f32), &self.tiles[index]);
            loom_quad(x, y, w, h, 4., 4., 4., 4., 0x3390ecff, 0., 0);
            if !self.photos.is_empty() {
                self.photo(index, time);
            }
            let badge = tile.badge.at(time);
            let (across, down) = (left + badge[0] - 12., top + badge[1] - 6.);
            self.enter([across, down, 24., 12.], [tile.badge, Track::still([24., 12.])], f64::INFINITY, time);
            let [x, y] = [across, down].map(|side| side as f32);
            loom_shadow(x, y, 24., 12., 6., 6., 6., 6., 0., 1., 3., 0., false, 0x00000080);
            loom_quad(x, y, 24., 12., 6., 6., 6., 6., 0x000000ff, 0., 0);
            loom_text_paint(7, 0, (across + 4.) as f32, (down + 9.) as f32, 1., 1., false, 0);
            self.leave();
        }

        fn alone(&self, time: f64) -> Scene {
            let mut other = Stage::default();
            swap(&mut other);
            let scene = Self { carries: false, ..self.clone() }.paint(time);
            swap(&mut other);
            scene
        }
    }

    fn numbers(shape: &Shape) -> Vec<f64> {
        match shape {
            Shape::Quad(bounds, ..) | Shape::Shadow(bounds, ..) => sides(bounds).to_vec(),
            Shape::Text(_, _, x, baseline, ..) => vec![f64::from(*x), f64::from(*baseline)],
            Shape::Image(draw) => [sides(&draw.bounds), sides(&draw.image)].concat(),
            _ => vec![],
        }
    }

    fn assert_same(carried: &Scene, painted: &Scene) {
        assert_eq!(carried.items().len(), painted.items().len());
        for (a, b) in carried.items().iter().zip(painted.items()) {
            assert_eq!(std::mem::discriminant(&a.shape), std::mem::discriminant(&b.shape));
            let near = |a: &[f64], b: &[f64]| a.iter().zip(b).all(|(a, b)| (a - b).abs() < 1e-3);
            assert!(near(&numbers(&a.shape), &numbers(&b.shape)) && near(&sides(&a.clip), &sides(&b.clip)), "{:?} {:?}", numbers(&a.shape), numbers(&b.shape));
        }
    }

    fn moved(time: f64) -> Option<Scene> {
        carried(time)?.shown()
    }

    #[test]
    fn a_carried_grid_is_the_grid_that_would_be_painted() {
        let _guard = exclusive();
        reset();
        let photo = hosted_photo(6, 4);
        for (from, to, offset) in [(3, 4, 0.), (4, 5, 210.), (5, 4, 210.), (4, 3, 77.5)] {
            let mut grid = Grid { photos: vec![photo], ..Grid::new(60, from, offset) };
            grid.zoom(to, 2.);
            assert!(grid.paint(2.) == grid.alone(2.));
            for time in (1..36).map(|step| 2. + f64::from(step) * TICK) {
                assert_same(&moved(time).unwrap(), &grid.alone(time));
            }
            assert!(moved(2. + LASTS).is_none());
        }
        reset();
    }

    #[test]
    fn a_grid_interrupted_at_any_moment_stays_where_it_would_be_painted() {
        let _guard = exclusive();
        reset();
        let mut grid = Grid { photos: (0..23).map(|_| empty_photo()).collect(), ..Grid::new(40, 3, 50.) };
        let (mut seed, mut moves, mut arrived) = (1u32, 0, 0);
        for step in 1..1500 {
            let time = f64::from(step) * TICK;
            seed = seed.wrapping_mul(1_664_525).wrapping_add(1_013_904_223);
            let chance = seed >> 16;
            if chance % 13 == 0 {
                grid.zoom(2 + chance as usize / 13 % 4, time);
            }
            if chance % 29 == 0 {
                grid.offset = f64::from(chance % 300) / 2.;
            }
            if chance % 31 == 0 && arrived < grid.photos.len() {
                show_photo(grid.photos[arrived], 6, 4);
                arrived += 1;
            }
            let is_slid = chance % 7 != 0 || {
                let by = f64::from(chance % 40) / 2. - 10.;
                grid.offset += by;
                loom_carry_slide(0, -by)
            };
            let is_asked = chance % 13 == 0 || chance % 29 == 0 || !is_slid;
            match moved(time).filter(|_| !is_asked) {
                Some(scene) => {
                    assert_same(&scene, &grid.alone(time));
                    assert!(!loom_carry_slides());
                    moves += 1;
                }
                None => assert!(grid.paint(time) == grid.alone(time)),
            }
        }
        assert!(moves > 600 && arrived == grid.photos.len(), "{moves} {arrived}");
        reset();
    }

    fn part(x: f64, width: f64, margin: f64) -> LoomPart {
        LoomPart { x: x - width / 2., y: 10., width, height: 40., margin, is_seen: x + width / 2. + margin >= 0., ..LoomPart::default() }
    }

    fn flown(resizes: bool, margin: f64, change: impl FnOnce(LoomPart) -> LoomPart, paint: impl FnOnce(f32, f32)) -> Option<Scene> {
        reset();
        let (from, to) = if margin < 0. { (-100., 100.) } else { (50., 150.) };
        let center = Track { from: [from, 30.], to: [to, 30.], start: Some(0.) };
        let size = if resizes { Track { from: [40., 40.], to: [60., 40.], start: Some(0.) } } else { Track::still([40., 40.]) };
        begin(rect(0., 0., 200., 200.), 2.);
        loom_quad(0., 0., 200., 200., 0., 0., 0., 0., 0x101010ff, 0., 0);
        start(nothing);
        let ([x, _], [width, _]) = (center.at(0.1), size.at(0.1));
        let place = change(part(x, width, margin.abs()));
        enter(place, [center, size], 0.1);
        if place.is_seen {
            paint((x - width / 2.) as f32, width as f32);
        }
        loom_carry_leave();
        end();
        let scene = moved(0.2);
        reset();
        scene
    }

    fn quad(x: f32, width: f32) {
        loom_quad(x, 10., width, 40., 0., 0., 0., 0., 0xff0000ff, 0., 0);
    }

    #[test]
    fn a_shape_that_is_tied_to_its_part_is_carried() {
        for resizes in [false, true] {
            assert!(flown(resizes, 60., |part| part, quad).is_some());
            assert!(flown(resizes, 60., |part| part, |x, width| loom_quad(x, 10., width, 40., 8., 8., 8., 8., 0xff0000ff, 1., 0xffffffff)).is_some());
        }
        assert!(flown(false, 60., |part| part, |x, _| loom_quad(x + 5., 20., 7., 7., 0., 0., 0., 0., 0xff0000ff, 0., 0)).is_some());
        assert!(flown(false, 60., |part| part, |x, _| loom_text_paint(7, 0, x, 20., 1., 1., false, 0)).is_some());
    }

    #[test]
    fn a_shape_that_time_changes_in_another_way_is_painted_again() {
        let fitted = |x: f32, width: f32| loom_quad(x, 10., width, 40., 20., 20., 20., 20., 0xff0000ff, 0., 0);
        assert!(flown(true, 60., |part| part, fitted).is_none());
        assert!(flown(true, 60., |part| part, |x, _| loom_quad(x + 5., 20., 7., 7., 0., 0., 0., 0., 0xff0000ff, 0., 0)).is_none());
        assert!(flown(true, 60., |part| part, |x, _| loom_text_paint(7, 0, x, 20., 1., 1., false, 0)).is_none());
        assert!(flown(true, 60., |part| part, |x, width| {
            loom_gradient(90.);
            loom_gradient_stop(0., 0xff0000ff);
            loom_gradient_stop(1., 0x0000ffff);
            quad(x, width);
        }).is_none());
        assert!(flown(false, 60., |part| part, |x, _| {
            loom_path_begin();
            loom_path_move(x, 10.);
            loom_path_line(x + 40., 20.);
            loom_path_line(x, 50.);
            loom_path_close();
            loom_path_fill(0xff0000ff, false);
        }).is_none());
        assert!(flown(false, 60., |part| LoomPart { snaps: true, ..part }, quad).is_none());
        assert!(flown(false, 60., |part| part, |x, width| {
            quad(x, width);
            loom_carry_halt();
        }).is_none());
        assert!(flown(false, 60., |part| part, |x, width| {
            quad(x, width);
            loom_carry_rest();
        }).is_none());
    }

    #[test]
    fn a_scene_with_layers_is_painted_again() {
        assert!(flown(false, 60., |part| part, |x, width| {
            assert!(loom_group_begin(x, 10., width, 40., true));
            quad(x, width);
            loom_group_end(0, 0.5);
        }).is_none());
        assert!(flown(false, 60., |part| part, |x, width| {
            assert!(loom_fade_begin());
            quad(x, width);
            quad(x + 10., width);
            assert!(loom_fade_end(0.5));
        }).is_none());
    }

    #[test]
    fn a_part_that_comes_in_is_painted() {
        assert!(flown(false, -10., |part| part, |_, _| panic!("the part is outside")).is_none());
        assert!(flown(false, -200., |part| part, quad).is_some());
    }

    #[test]
    fn a_photo_that_arrives_during_a_flight_is_shown() {
        let _guard = exclusive();
        reset();
        let photos = [empty_photo(), empty_photo(), hosted_photo(6, 4)];
        let mut grid = Grid { photos: photos.to_vec(), ..Grid::new(60, 3, 0.) };
        grid.zoom(5, 2.);
        assert!(grid.paint(2.) == grid.alone(2.));
        for step in 1..36 {
            let time = 2. + f64::from(step) * TICK;
            match step {
                7 => show_photo(photos[1], 6, 4),
                20 => show_photo(photos[0], 6, 4),
                _ => {}
            }
            assert_same(&moved(time).unwrap(), &grid.alone(time));
        }
        reset();
    }

    #[test]
    fn a_part_that_comes_in_before_its_photo_waits_for_it() {
        extern "C" fn late(part: u32) {
            assert_eq!(part, 1);
            let photo = PHOTO.get();
            loom_carry_enter(LoomPart { x: 30., y: 100., width: 40., height: 40., margin: 0., is_seen: true, ..LoomPart::default() });
            if media::is_there(photo) {
                assert!(media::loom_image_paint(photo, 0., 30., 100., 40., 40., 30., 100., 40., 40., 0., 0., 0., 0., 0, 1., 1.));
            } else {
                loom_carry_postpone(photo);
            }
            loom_carry_leave();
        }
        let _guard = exclusive();
        reset();
        let photo = empty_photo();
        PHOTO.set(photo);
        begin(rect(0., 0., 200., 200.), 2.);
        start(late);
        loom_quad(0., 0., 200., 200., 0., 0., 0., 0., 0x101010ff, 0., 0);
        let row = Track { from: [-60., 120.], to: [50., 120.], start: Some(0.) };
        enter(LoomPart { x: -80., y: 100., width: 40., height: 40., margin: f64::INFINITY, is_seen: true, ..LoomPart::default() }, [row, Track::still([40.; 2])], 0.);
        enter(LoomPart { x: -80., y: 100., width: 40., height: 40., margin: 0., ..LoomPart::default() }, [Track::still([20.; 2]), Track::still([40.; 2])], 0.);
        loom_carry_postpone(0);
        loom_carry_leave();
        enter(LoomPart { x: -80., y: 150., width: 40., height: 40., margin: f64::INFINITY, is_seen: true, ..LoomPart::default() }, [Track::still([20., 70.]), Track::still([40.; 2])], 0.);
        loom_carry_leave();
        loom_carry_leave();
        end();
        assert_eq!(moved(0.02).unwrap().items().len(), 1);
        assert_eq!(moved(0.2).unwrap().items().len(), 1);
        assert!(awaits(photo));
        show_photo(photo, 4, 4);
        assert_eq!(moved(0.25).unwrap().items().len(), 2);
        assert!(!awaits(photo));
        reset();
    }

    #[test]
    fn a_shape_past_the_window_comes_in_with_its_part() {
        reset();
        let center = Track { from: [-30., 30.], to: [130., 30.], start: Some(0.) };
        let paint = || {
            begin(rect(0., 0., 200., 200.), 2.);
            loom_quad(0., 0., 200., 200., 0., 0., 0., 0., 0x101010ff, 0., 0);
            start(nothing);
            let [x, _] = center.at(0.);
            enter(part(x, 40., 60.), [center, Track::still([40.; 2])], 0.);
            quad(x as f32 - 20., 40.);
            loom_carry_leave();
            end()
        };
        assert_eq!(paint().items().len(), 1);
        assert_eq!(moved(0.2).unwrap().items().len(), 2);
        reset();
    }

    #[test]
    fn a_part_that_flies_and_comes_back_is_painted_again() {
        for flies in [false, true] {
            reset();
            let row = Track { from: [100., 20.], to: [100., 220.], start: Some(0.) };
            let child = if flies { Track { from: [90., 20.], to: [100., 20.], start: Some(0.) } } else { Track::still([100., 20.]) };
            begin(rect(0., 0., 200., 200.), 2.);
            loom_quad(0., 0., 200., 200., 0., 0., 0., 0., 0x101010ff, 0., 0);
            start(nothing);
            let (x, y) = (child.at(0.2)[0] - 20., row.at(0.2)[1] - 20.);
            enter(LoomPart { y, width: 200., height: 40., cuts: true, is_seen: true, ..LoomPart::default() }, [row, Track::still([200., 40.])], 0.2);
            enter(LoomPart { x, y, width: 40., height: 40., is_seen: true, ..LoomPart::default() }, [child, Track::still([40.; 2])], 0.2);
            loom_quad(x as f32, y as f32, 40., 40., 0., 0., 0., 0., 0xff0000ff, 0., 0);
            loom_carry_leave();
            loom_carry_leave();
            end();
            assert_eq!(moved(0.21).unwrap().items().len(), 2);
            assert!(!loom_carry_left(1));
            assert_eq!(moved(0.29).unwrap().items().len(), 1);
            assert!(loom_carry_left(1) && !loom_carry_left(0));
            assert_eq!(moved(0.21).is_none(), flies);
            assert_eq!(loom_carry_left(1), flies);
        }
        reset();
    }

    #[test]
    fn a_live_part_is_painted_alone_in_every_frame() {
        thread_local! {
            static SHOWN: Cell<[f64; 2]> = const { Cell::new([0.; 2]) };
        }
        fn strip() {
            let [x, time] = SHOWN.get();
            if time > 0.08 {
                loom_quad(x as f32, 10., (time * 100.) as f32, 4., 0., 0., 0., 0., 0x00ff00ff, 0., 0);
            }
            if time > 0.24 {
                loom_clip_push(x as f32, 10., 5., 5.);
                loom_clip_pop();
            }
        }
        extern "C" fn paint_strip(part: u32) {
            assert_eq!(part, 1);
            strip();
        }
        reset();
        let center = Track { from: [50., 30.], to: [150., 30.], start: Some(0.) };
        let paint = |time: f64| {
            begin(rect(0., 0., 200., 200.), 2.);
            start(paint_strip);
            let x = center.at(time)[0] - 20.;
            SHOWN.set([x, time]);
            enter(part(x + 20., 40., 60.), [center, Track::still([40.; 2])], time);
            quad(x as f32, 40.);
            enter(LoomPart { x, y: 10., width: 40., height: 40., margin: f64::INFINITY, is_seen: true, is_live: true, ..LoomPart::default() }, [Track::still([20.; 2]), Track::still([40.; 2])], time);
            strip();
            loom_carry_leave();
            loom_quad(x as f32 + 5., 10., 5., 5., 0., 0., 0., 0., 0xffffffff, 0., 0);
            loom_carry_leave();
            end()
        };
        let live = |time: f64| {
            SHOWN.set([SHOWN.get()[0], time]);
            moved(time)
        };
        for (from, count) in [(0., 2), (0.1, 3)] {
            assert_eq!(paint(from).items().len(), count);
            assert_eq!(live(from + 0.02).unwrap().items().len(), count);
            let carried = live(0.2).unwrap();
            assert_eq!(carried.items().len(), 3);
            assert_same(&carried, &paint(0.2));
            assert!(live(0.25).is_none());
        }
        reset();
    }

    #[test]
    fn a_row_that_is_replayed_stays_in_a_carried_scene() {
        reset();
        let row = || {
            loom_quad(10., 120., 100., 40., 6., 6., 6., 6., 0x3390ecff, 0., 0);
            loom_clip_push(20., 125., 50., 20.);
            loom_quad(15., 120., 80., 30., 0., 0., 0., 0., 0xff0000ff, 0., 0);
            loom_clip_pop();
            loom_quad(80., 125., 10., 10., 0., 0., 0., 0., 0xffffffff, 0., 0);
        };
        let center = Track { from: [50., 30.], to: [150., 30.], start: Some(0.) };
        let frame = |time: f64, replayed: Option<(u32, LoomStretch)>, is_inside: bool| {
            begin(rect(0., 0., 200., 200.), 2.);
            start(nothing);
            let x = center.at(time)[0] - 20.;
            enter(part(x + 20., 40., 60.), [center, Track::still([40.; 2])], time);
            quad(x as f32, 40.);
            if !is_inside {
                loom_carry_leave();
            }
            let (number, stretch) = match replayed {
                Some((number, stretch)) => (loom_replay_number(), loom_replay(number, stretch.start, stretch.end, 0., 0.)),
                None => {
                    loom_record_begin();
                    row();
                    (loom_replay_number(), loom_record_end())
                }
            };
            assert!(stretch.whole);
            if is_inside {
                loom_carry_leave();
            }
            (end(), (number, stretch))
        };
        let (_, recorded) = frame(0., None, false);
        frame(0.05, Some(recorded), false);
        let carried = moved(0.1).unwrap();
        let (painted, recorded) = frame(0.1, None, false);
        assert_eq!(carried.items().len(), 4);
        assert_same(&carried, &painted);
        frame(0.15, Some(recorded), true);
        assert!(moved(0.2).is_none() && !loom_carry_finish());
        reset();
    }

    #[test]
    fn a_kept_scene_lasts_as_long_as_it_is_told() {
        reset();
        let center = Track { from: [50., 30.], to: [150., 30.], start: Some(0.) };
        let paint = |halts: bool| {
            begin(rect(0., 0., 200., 200.), 2.);
            start(nothing);
            let [x, _] = center.at(0.);
            enter(part(x, 40., 60.), [center, Track::still([40.; 2])], 0.);
            quad(x as f32 - 20., 40.);
            loom_carry_until(0.2);
            if halts {
                loom_carry_halt();
            }
            loom_carry_leave();
            end();
        };
        paint(false);
        assert!(stage(|s| s.carry.lasts));
        assert!(moved(0.19).is_some() && moved(0.2).is_none());
        paint(true);
        assert!(!loom_carry_finish());
        reset();
    }

    #[test]
    fn a_photo_with_other_pixels_is_not_moved() {
        let _guard = exclusive();
        reset();
        let photo = hosted_photo(6, 4);
        let mut grid = Grid { photos: vec![photo], ..Grid::new(60, 3, 0.) };
        grid.zoom(4, 2.);
        grid.paint(2.);
        assert!(moved(2. + TICK).is_some());
        show_photo(photo, 4, 6);
        assert!(moved(2. + 2. * TICK).is_none());
        reset();
    }

    #[test]
    fn nothing_of_a_flight_is_held_after_it_landed() {
        let _guard = exclusive();
        reset();
        let mut grid = Grid { photos: vec![hosted_photo(6, 4)], ..Grid::new(60, 3, 0.) };
        grid.zoom(4, 2.);
        grid.paint(2.);
        assert!(moved(2. + TICK).is_some());
        assert!(stage(|s| !s.carry.asides.is_empty() && !s.carry.photos.is_empty()));
        Grid { carries: false, ..grid }.paint(2. + LASTS);
        assert!(stage(|s| {
            let Carry { kept, sent, asides, photos, late, lives, notes, parts, .. } = &s.carry;
            kept.is_none() && [sent.capacity(), asides.capacity(), photos.capacity(), late.capacity(), lives.capacity(), notes.capacity(), parts.capacity()] == [0; 7]
        }));
        reset();
    }
}
