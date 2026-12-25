use super::{flight, media, stage};
use gpui::{Bounds, Pixels, PlatformWindow, Scene};
use safer_ffi::prelude::*;
use std::cell::{Cell, RefCell};
use std::io::Write;

const WARM: i32 = 30;
const LAST: i32 = 245;
const SAMPLES: usize = 11;
const PHOTOS: std::time::Duration = std::time::Duration::from_millis(300);
const NOWHERE: Edges = [f64::INFINITY, f64::INFINITY, f64::NEG_INFINITY, f64::NEG_INFINITY];

type Edges = [f64; 4];

#[derive(Clone, Copy)]
struct Leg {
    from: [f64; 2],
    to: [f64; 2],
    pace: Option<usize>,
}

impl Leg {
    fn new(from: [f64; 2], to: [f64; 2], pace: u32) -> Self {
        Self { from, to, pace: (pace as usize).checked_sub(1) }
    }

    fn at(&self, progress: &[f64], lands: bool) -> [f64; 2] {
        let Some(pace) = self.pace.filter(|_| !lands) else { return self.to };
        std::array::from_fn(|i| self.from[i] + (self.to[i] - self.from[i]) * progress[pace])
    }
}

#[derive(Clone, Copy)]
struct Owner {
    parent: Option<usize>,
    shift: [f64; 2],
    center: Leg,
    size: Leg,
    margin: Option<f64>,
    cuts: bool,
    snaps: bool,
    style: u32,
    lasts: bool,
    painted: bool,
    ahead: bool,
    gone: bool,
    came: bool,
    asks: bool,
    later: Option<usize>,
}

#[derive(Clone, Copy)]
struct Spot {
    edges: Edges,
    view: Edges,
    visited: bool,
    inside: bool,
}

fn touches(a: Edges, b: Edges, margin: f64) -> bool {
    a[0] - margin <= b[2] && a[2] + margin >= b[0] && a[1] - margin <= b[3] && a[3] + margin >= b[1]
}

impl Owner {
    fn spot(&self, parent: Spot, progress: &[f64]) -> Spot {
        let lands = self.gone && !self.lasts;
        let ([x, y], [w, h]) = (self.center.at(progress, lands), self.size.at(progress, lands));
        let (left, top) = (parent.edges[0] + self.shift[0] + (x - w / 2.), parent.edges[1] + self.shift[1] + (y - h / 2.));
        let edges = [left, top, left + w, top + h];
        let visited = parent.inside;
        let inside = visited && self.margin.is_none_or(|margin| touches(edges, parent.view, margin));
        let view = match self.cuts {
            true if touches(parent.view, edges, 0.) => {
                let [a, b] = [parent.view, edges];
                [a[0].max(b[0]), a[1].max(b[1]), a[2].min(b[2]), a[3].min(b[3])]
            }
            true => NOWHERE,
            false => parent.view,
        };
        Spot { edges, view, visited, inside }
    }
}

struct Clip {
    parent: Option<usize>,
    owner: Option<usize>,
    off: Edges,
}

struct Mark {
    first: usize,
    owner: Option<usize>,
    clip: Option<usize>,
}

#[derive(Clone, Copy)]
struct Wait {
    id: u32,
    wish: u32,
    later: u32,
    placed: bool,
    owner: Option<usize>,
    at: usize,
    after: usize,
    numbers: [f32; 11],
    tint: u32,
}

#[derive(Clone, Copy)]
struct Ask {
    wait: usize,
    wish: u32,
    grows: bool,
}

struct Later {
    owner: usize,
    at: usize,
    after: usize,
    cut: Option<usize>,
    clip: Bounds<Pixels>,
}

struct Part {
    at: usize,
    items: usize,
    first: usize,
    marks: usize,
    owners: std::ops::Range<usize>,
    parent: Option<usize>,
    cut: Option<usize>,
    clip: Bounds<Pixels>,
}

struct Row {
    key: [usize; 2],
    items: std::ops::Range<usize>,
    marks: std::ops::Range<usize>,
    owners: std::ops::Range<usize>,
    clips: std::ops::Range<usize>,
    laters: std::ops::Range<usize>,
    parent: Option<usize>,
    others: [usize; 4],
}

struct Held {
    part: Part,
    marks: Vec<Mark>,
    waits: Vec<Wait>,
    owners: usize,
    paces: usize,
    fades: usize,
}

#[derive(Default)]
struct Book {
    all: String,
    laters: Vec<Option<Later>>,
    begun: Vec<[usize; 3]>,
    parts: Vec<Option<Part>>,
    rows: Vec<Row>,
    row: Option<Row>,
    last: Option<Box<Book>>,
    has_moved: bool,
    is_part: bool,
    is_styled: bool,
    photos: Vec<(usize, media::Photo)>,
    seen: Vec<bool>,
    before: Vec<[bool; 2]>,
    waits: Vec<Wait>,
    fades: Vec<usize>,
    owners: Vec<Owner>,
    spots: Vec<Spot>,
    trail: Vec<Vec<Spot>>,
    paces: usize,
    samples: Vec<Vec<f64>>,
    clips: Vec<Clip>,
    marks: Vec<Mark>,
    open: Vec<usize>,
    cut: Vec<usize>,
    view: Bounds<Pixels>,
    base: stage::Scene,
    why: Option<char>,
    until: Option<f64>,
    asked: u32,
    slid: u32,
    slid_before: u32,
    bar: Option<f64>,
}

type Progress = extern "C" fn(f64, *mut f64, u32) -> bool;
type Paint = extern "C" fn(u32, u32);
type Again = extern "C" fn(u32, f64) -> bool;
type Asking = extern "C" fn(u32) -> u32;

thread_local! {
    static BOOK: RefCell<Book> = RefCell::default();
    static PROGRESS: Cell<Option<Progress>> = const { Cell::new(None) };
    static ASK: Cell<Option<Asking>> = const { Cell::new(None) };
    static LATE: Cell<Option<Paint>> = const { Cell::new(None) };
    static AGAIN: Cell<Option<Again>> = const { Cell::new(None) };
    static BINDS: Cell<bool> = const { Cell::new(false) };
    static TICK: Cell<i32> = const { Cell::new(-WARM) };
    static SHOTS: RefCell<Option<Shots>> = const { RefCell::new(None) };
    static FRESH: RefCell<Vec<(u32, bool)>> = const { RefCell::new(Vec::new()) };
    static JUST: Cell<bool> = const { Cell::new(false) };
    static WHEEL: Cell<bool> = const { Cell::new(false) };
    static REACH: Cell<[f64; 2]> = const { Cell::new([0.; 2]) };
    static NEXT: Cell<Option<Option<f64>>> = const { Cell::new(None) };
    static WHYS: RefCell<String> = const { RefCell::new(String::new()) };
    static ASKED: Cell<char> = const { Cell::new('-') };
    static ALL: RefCell<Vec<(i32, String)>> = const { RefCell::new(Vec::new()) };
    static AHEAD: RefCell<String> = const { RefCell::new(String::new()) };
}

struct Shots {
    ticks: Vec<i32>,
    sums: std::fs::File,
    items: std::fs::File,
    tiles: std::fs::File,
    path: String,
}

fn sides(b: &Bounds<Pixels>) -> Edges {
    [b.left(), b.top(), b.right(), b.bottom()].map(|v| f64::from(f32::from(v)))
}

fn area([left, top, right, bottom]: Edges) -> Bounds<Pixels> {
    stage::rect(left as f32, top as f32, (right - left) as f32, (bottom - top) as f32)
}

pub fn noise(at: f64) -> f64 {
    at.abs().max(1.) * 2e-7
}

pub fn tidy(off: f64, at: f64) -> f64 {
    let near = (off * 256.).round() / 256.;
    if (near - off).abs() <= noise(at) { near } else { off }
}

impl Book {
    fn note(&mut self, first: usize) {
        self.marks.push(Mark { first, owner: self.open.last().copied(), clip: self.cut.last().copied() });
    }

    fn root(&self) -> Spot {
        Spot { edges: [0.; 4], view: sides(&self.view), visited: true, inside: true }
    }

    fn trace(&mut self, owner: &Owner, now: Spot, [up, down]: [f64; 2]) -> Vec<Spot> {
        if let Some(parent) = owner.parent
            && self.trail[parent].is_empty()
        {
            let (of, at) = (self.owners[parent], self.spots[parent]);
            self.trail[parent] = self.trace(&of, at, [0.; 2]);
        }
        let from = |sample: usize| owner.parent.map_or_else(|| self.root(), |parent| self.trail[parent][sample]);
        let later = (1..self.samples.len()).map(|sample| {
            let mut spot = owner.spot(from(sample), &self.samples[sample]);
            (spot.view[1], spot.view[3]) = (spot.view[1] - up, spot.view[3] + down);
            spot
        });
        std::iter::once(now).chain(later).collect()
    }

    fn fill(&mut self, id: u32, is_first: bool, time: f64) -> Result<(), char> {
        if !is_first {
            return Err('x');
        }
        (0..self.waits.len()).try_for_each(|index| if self.waits[index].id == id { self.put(index, time) } else { Ok(()) })
    }

    fn put(&mut self, index: usize, time: f64) -> Result<(), char> {
        let Wait { id, owner, at, after, numbers: [x, y, w, h, a, b, c, d, opacity, grows, fills], tint, .. } = self.waits[index];
        if fills == 0. {
            return Err('x');
        }
        let (wide, high) = media::sides(id);
        let aspect = f64::from(wide) / f64::from(high);
        let width = f64::from(w).max(f64::from(h) * aspect);
        let (iw, ih) = (width as f32, (width / aspect) as f32);
        let data = media::drawn(id, time, [iw, ih], tint, grows).ok_or('x')?;
        if let Some(owner) = owner {
            self.photos.push((owner, media::Photo::new(id, tint, iw, data.clone())));
        }
        let image = stage::rect(x + (w - iw) / 2., y + (h - ih) / 2., iw, ih);
        if !self.base.insert(at, media::Draw { bounds: stage::rect(x, y, w, h), image, radii: stage::corners(a, b, c, d), opacity, data }) {
            return Err('u');
        }
        (self.waits[index].id, self.waits[index].placed) = (0, true);
        self.waits[index + 1..].iter_mut().for_each(|wait| wait.at += 1);
        self.carry(after + 1, at, 1, 0);
        Ok(())
    }

    fn end(&self, index: usize) -> Edges {
        let owner = &self.owners[index];
        let from = owner.parent.map_or([0.; 4], |parent| self.end(parent));
        let ([x, y], [w, h]) = (owner.center.to, owner.size.to);
        let (left, top) = (from[0] + owner.shift[0] + (x - w / 2.), from[1] + owner.shift[1] + (y - h / 2.));
        [left, top, left + w, top + h]
    }

    fn settles(&self, index: usize, progress: &[f64]) -> bool {
        let owner = &self.owners[index];
        owner.size.at(progress, owner.gone && !owner.lasts) == owner.size.to || touches(self.end(index), sides(&self.view), 60.)
    }

    fn coming(&self, spots: &[Spot], progress: &[f64]) -> Vec<Ask> {
        let asks = self.waits.iter().enumerate().filter_map(|(wait, Wait { wish, later, owner, .. })| {
            let owner = owner.filter(|&owner| spots[owner].inside)?;
            let grows = *later > 0 && self.settles(owner, progress);
            let wish = if grows { *later } else { *wish };
            (wish > 0).then_some(Ask { wait, wish, grows })
        });
        asks.collect()
    }

    fn drop_photo(&mut self, index: usize) -> Result<(), char> {
        let Wait { owner, at, after, .. } = self.waits[index];
        if !self.base.remove(at) {
            return Err('u');
        }
        self.photos.retain(|(of, _)| Some(*of) != owner);
        self.waits[index + 1..].iter_mut().for_each(|wait| wait.at -= 1);
        self.carry(after + 1, at + 1, -1, 0);
        self.waits[index].placed = false;
        Ok(())
    }

    fn meet(&mut self, Ask { wait: index, grows, .. }: Ask, id: u32, time: f64) -> Result<(), char> {
        if grows {
            if self.waits[index].placed {
                self.drop_photo(index)?;
            }
            self.waits[index].later = 0;
        }
        (self.waits[index].id, self.waits[index].wish) = (id, 0);
        if media::sides(id) == (0, 0) { Ok(()) } else { self.put(index, time) }
    }

    fn is_plain(&self) -> bool {
        if !self.is_styled {
            return true;
        }
        let ends = self.marks.iter().skip(1).map(|mark| mark.first).chain([self.base.len() as usize]);
        let mut painted = self.marks.iter().zip(ends).filter(|(mark, end)| *end > mark.first).filter_map(|(mark, _)| mark.owner);
        painted.all(|owner| self.is_bare(owner))
    }

    fn is_bare(&self, owner: usize) -> bool {
        let mut up = self.owners[owner].parent;
        while let Some(parent) = up {
            if self.owners[parent].style > 1 {
                return false;
            }
            up = self.owners[parent].parent;
        }
        self.owners[owner].style == 0
    }

    fn due(&self, spots: &[Spot]) -> Vec<usize> {
        self.owners.iter().zip(spots).filter(|(owner, spot)| spot.inside && !owner.painted).filter_map(|(owner, _)| owner.later).collect()
    }

    fn hold(&mut self, part: Part) -> Held {
        let line = |mut next: Option<usize>, above: &dyn Fn(usize) -> Option<usize>| {
            let mut line = Vec::new();
            while let Some(at) = next {
                line.push(at);
                next = above(at);
            }
            line.reverse();
            line
        };
        self.open = line(part.parent, &|at| self.owners[at].parent);
        self.cut = line(part.cut, &|at| self.clips[at].parent);
        self.is_part = true;
        let (marks, waits) = (std::mem::take(&mut self.marks), std::mem::take(&mut self.waits));
        self.note(0);
        Held { part, marks, waits, owners: self.owners.len(), paces: self.paces, fades: self.fades.len() }
    }

    fn resume(&mut self, index: usize) -> Option<Held> {
        let Later { owner, at, after, cut, clip } = self.laters[index].take()?;
        self.owners[owner].painted = true;
        Some(self.hold(Part { at, items: 0, first: after + 1, marks: 0, owners: 0..0, parent: Some(owner), cut, clip }))
    }

    fn settle(&mut self, held: Held, frame: stage::Frame) -> Result<Part, char> {
        let Held { part, marks, waits, owners, paces, fades } = held;
        self.is_part = false;
        let (own_marks, own_waits) = (std::mem::replace(&mut self.marks, marks), std::mem::replace(&mut self.waits, waits));
        let (end, last) = (part.at + part.items, part.first + part.marks);
        if let Some(why) = self.why {
            return Err(why);
        }
        if (self.paces, self.fades.len()) != (paces, fades) || self.fades.iter().any(|item| (part.at..end).contains(item)) {
            return Err('o');
        }
        if self.is_styled && !part.parent.into_iter().chain(owners..self.owners.len()).all(|owner| self.is_bare(owner)) {
            return Err('s');
        }
        let (items, count) = (self.base.splice(part.at..end, frame).ok_or('u')?, own_marks.len());
        for owner in &mut self.owners[part.owners.clone()] {
            (owner.painted, owner.asks, owner.later) = (true, false, None);
        }
        for later in self.laters.iter_mut().filter(|later| later.as_ref().is_some_and(|later| (part.first..last).contains(&later.after))) {
            *later = None;
        }
        let (from, to) = (self.waits.partition_point(|wait| wait.after < part.first), self.waits.partition_point(|wait| wait.after < last));
        self.waits[to..].iter_mut().for_each(|wait| {
            (wait.at, wait.after) = (wait.at + items - part.items, wait.after + count - part.marks);
        });
        self.carry(last, end, items.cast_signed() - part.items.cast_signed(), count.cast_signed() - part.marks.cast_signed());
        drop(self.marks.splice(part.first..last, own_marks.into_iter().map(|mark| Mark { first: mark.first + part.at, ..mark })));
        drop(self.waits.splice(from..to, own_waits.into_iter().map(|wait| Wait { at: wait.at + part.at, after: wait.after + part.first, ..wait })));
        Ok(Part { items, marks: count, owners: owners..self.owners.len(), ..part })
    }

    fn carry(&mut self, first: usize, at: usize, items: isize, marks: isize) {
        let add = |value: &mut usize, by: isize| *value = value.wrapping_add_signed(by);
        self.marks[first..].iter_mut().for_each(|mark| add(&mut mark.first, items));
        self.fades.iter_mut().filter(|item| **item >= at).for_each(|item| add(item, items));
        for later in self.laters.iter_mut().flatten().filter(|later| later.after >= first) {
            add(&mut later.at, items);
            add(&mut later.after, marks);
        }
        for row in &mut self.rows {
            if row.marks.start >= first {
                add(&mut row.items.start, items);
                add(&mut row.marks.start, marks);
            }
            if row.marks.end > first {
                add(&mut row.items.end, items);
                add(&mut row.marks.end, marks);
            }
        }
        for part in self.parts.iter_mut().flatten() {
            if part.first >= first {
                add(&mut part.at, items);
                add(&mut part.first, marks);
            } else if first < part.first + part.marks {
                add(&mut part.items, items);
                add(&mut part.marks, marks);
            }
        }
    }

    fn others(&self) -> [usize; 4] {
        [self.paces, self.fades.len(), self.parts.len(), self.waits.len()]
    }

    fn begin_row(&mut self, at: usize) {
        let [marks, owners, clips, laters] = [self.marks.len(), self.owners.len(), self.clips.len(), self.laters.len()].map(|from| from..from);
        self.row = Some(Row { key: [at, at], items: at..at, marks, owners, clips, laters, parent: self.open.last().copied(), others: self.others() });
    }

    fn end_row(&mut self, at: usize) -> bool {
        let Some(mut row) = self.row.take() else { return false };
        let ([paces, fades, parts, _], [.., waits]) = (self.others(), row.others);
        let is_plain = [paces, fades, parts] == row.others[..3] && !self.owners[row.owners.start..].iter().any(|owner| owner.asks) && !self.waits[waits..].iter().any(|wait| wait.wish > 0 || wait.later > 0);
        if is_plain && at > row.items.start {
            (row.key[1], row.items.end, row.marks.end, row.owners.end) = (at, at, self.marks.len(), self.owners.len());
            (row.clips.end, row.laters.end) = (self.clips.len(), self.laters.len());
            self.rows.push(row);
        }
        is_plain
    }

    fn row(&self, key: [usize; 2], is_still: bool) -> Option<&Row> {
        let row = &self.rows[self.rows.binary_search_by_key(&key, |row| row.key).ok()?];
        let keeps_laters = row.laters.is_empty() || is_still && self.laters[row.laters.clone()].iter().all(Option::is_some);
        (keeps_laters && row.items.len() == key[1] - key[0]).then_some(row)
    }

    fn copy(&mut self, last: &Book, row: &Row, by: [f64; 2], at: usize) {
        let (parent, cut) = (self.open.last().copied(), self.cut.last().copied());
        let edges = |book: &Book, owner: Option<usize>| owner.map_or([0.; 4], |owner| book.spots[owner].edges);
        let (now, then) = (edges(self, parent), edges(last, row.parent));
        let off = |i: usize| by[i % 2] - (now[i] - then[i]);
        let (marks, owners, clips, laters) = (self.marks.len(), self.owners.len(), self.clips.len(), self.laters.len());
        let own = |index: Option<usize>, range: &std::ops::Range<usize>, first: usize| index.filter(|index| range.contains(index)).map(|index| index - range.start + first);
        for owner in &last.owners[row.owners.clone()] {
            let mut owner = Owner { parent: own(owner.parent, &row.owners, owners), later: own(owner.later, &row.laters, laters), ..*owner };
            if owner.parent.is_none() {
                (owner.parent, owner.shift) = (parent, [owner.shift[0] + off(0), owner.shift[1] + off(1)]);
            }
            let spot = owner.spot(owner.parent.map_or_else(|| self.root(), |parent| self.spots[parent]), &self.samples[0]);
            (owner.ahead, owner.gone, owner.came) = (!spot.visited, !spot.visited, spot.inside);
            self.is_styled |= owner.style > 0;
            self.owners.push(owner);
            self.spots.push(spot);
        }
        for clip in &last.clips[row.clips.clone()] {
            let owner = own(clip.owner, &row.owners, owners);
            let moved = if owner.is_some() { clip.off } else { std::array::from_fn(|i| clip.off[i] + off(i)) };
            self.clips.push(Clip { parent: own(clip.parent, &row.clips, clips).or(cut), owner: owner.or(parent), off: moved });
        }
        let placed = |mark: &Mark| Mark { first: mark.first - row.items.start + at, owner: own(mark.owner, &row.owners, owners).or(parent), clip: own(mark.clip, &row.clips, clips).or(cut) };
        self.marks.extend(last.marks[row.marks.clone()].iter().map(placed));
        let waits = last.waits.iter().filter(|wait| row.marks.contains(&wait.after));
        self.waits.extend(waits.map(|wait| {
            let shift = |i: usize| wait.numbers[i] + by[i] as f32;
            let mut numbers = wait.numbers;
            (numbers[0], numbers[1]) = (shift(0), shift(1));
            Wait { owner: own(wait.owner, &row.owners, owners).or(parent), at: wait.at - row.items.start + at, after: wait.after - row.marks.start + marks, numbers, ..*wait }
        }));
        let photos = last.photos.iter().filter_map(|(owner, photo)| own(Some(*owner), &row.owners, owners).map(|owner| (owner, photo.clone())));
        self.photos.extend(photos);
        let lates = last.laters[row.laters.clone()].iter().flatten();
        self.laters.extend(lates.map(|later| {
            let owner = own(Some(later.owner), &row.owners, owners).unwrap_or(later.owner);
            Some(Later { owner, at: later.at - row.items.start + at, after: later.after - row.marks.start + marks, cut: own(later.cut, &row.clips, clips).or(cut), clip: later.clip })
        }));
        let end = at + row.items.len();
        let (parent, others) = (parent, self.others());
        let row = Row {
            key: [at, end], items: at..end, marks: marks..self.marks.len(), owners: owners..self.owners.len(), clips: clips..self.clips.len(), laters: laters..self.laters.len(), parent, others,
        };
        self.rows.push(row);
    }

    fn shown(&self, spots: &[Spot]) -> Vec<usize> {
        let is_shown = |part: &Part| part.parent.is_none_or(|owner| spots[owner].inside);
        self.parts.iter().enumerate().filter(|(_, part)| part.as_ref().is_some_and(is_shown)).map(|(index, _)| index).collect()
    }

    fn follow(&self, spots: &mut Vec<Spot>, progress: &[f64]) -> Result<(), char> {
        for owner in &self.owners[spots.len()..] {
            let spot = owner.spot(owner.parent.map_or_else(|| self.root(), |parent| spots[parent]), progress);
            if spot.visited && owner.gone && owner.asks {
                return Err('r');
            }
            spots.push(spot);
        }
        Ok(())
    }

    fn spots(&self, progress: &[f64]) -> Result<Vec<Spot>, char> {
        let mut spots: Vec<Spot> = Vec::with_capacity(self.owners.len());
        for owner in &self.owners {
            let spot = owner.spot(owner.parent.map_or_else(|| self.root(), |parent| spots[parent]), progress);
            if spot.inside && !owner.painted && owner.later.is_none() {
                return Err('e');
            }
            if spot.visited && owner.gone && owner.asks {
                return Err('r');
            }
            spots.push(spot);
        }
        Ok(spots)
    }

    fn scene(&mut self, spots: &[Spot], inks: &[f64], is_first: bool) -> Result<stage::Scene, char> {
        let mut clips: Vec<Bounds<Pixels>> = Vec::with_capacity(self.clips.len());
        for clip in &self.clips {
            let outer = clip.parent.map_or(self.view, |parent| clips[parent]);
            let edges = clip.owner.map_or([0.; 4], |owner| spots[owner].edges);
            clips.push(outer.intersect(&area(std::array::from_fn(|i| edges[i] + clip.off[i]))));
        }
        let (mut next, mut fading) = (0, self.fades.iter().zip(inks).map(|(at, ink)| (*at, *ink as u32)).peekable());
        let mut mark = &Mark { first: 0, owner: None, clip: None };
        let mut why = None;
        let made = self.base.moved(|item| {
            while next < self.marks.len() && self.marks[next].first <= item {
                mark = &self.marks[next];
                next += 1;
            }
            let clip = mark.clip.map_or(self.view, |clip| clips[clip]);
            let ink = fading.next_if(|(at, _)| *at == item).map(|(_, ink)| ink);
            if ink.is_some_and(|ink| ink & 0xff == 0) {
                return None;
            }
            let Some(owner) = mark.owner else { return Some((clip, [0.; 4], [0.; 4], ink)) };
            let (now, then) = (self.spots[owner].edges, spots[owner].edges);
            if self.owners[owner].snaps && now != then {
                why = Some('k');
            }
            spots[owner].inside.then_some((clip, now, then, ink))
        });
        if let Some(why) = why {
            return Err(why);
        }
        let made = made.ok_or('u')?;
        if !is_first {
            for (owner, spot) in self.owners.iter_mut().zip(spots) {
                owner.gone |= (owner.painted || owner.later.is_some()) && !spot.visited;
                owner.came |= spot.inside;
            }
            self.seen = spots.iter().map(|spot| spot.inside).collect();
            self.slid = self.asked;
        }
        Ok(made)
    }
}

#[ffi_export]
pub fn loom_flight_pace(samples: c_slice::Ref<'_, f64>) {
    BOOK.with_borrow_mut(|book| {
        book.paces += 1;
        book.samples.resize_with(samples.len(), Vec::new);
        for (all, one) in book.samples.iter_mut().zip(samples.iter()) {
            all.push(*one);
        }
    });
}

fn enter(at: [f64; 2], center: Leg, size: Leg, margin: f64, flags: u32, count: u32) -> u32 {
    BOOK.with_borrow_mut(|book| {
        let parent = book.open.last().copied();
        let mut owner = Owner {
            parent,
            shift: [0.; 2],
            center,
            size,
            margin: (margin >= 0.).then_some(margin),
            cuts: flags & 1 > 0,
            snaps: flags & 2 > 0,
            lasts: flags & 4 > 0,
            style: flags >> 3,
            painted: false,
            ahead: false,
            gone: false,
            came: false,
            asks: false,
            later: None,
        };
        book.is_styled |= owner.style > 0;
        let reach = REACH.take();
        let from = parent.map_or_else(|| book.root(), |parent| book.spots[parent]);
        let [left, top, ..] = owner.spot(from, &book.samples[0]).edges;
        owner.shift = [at[0] - left, at[1] - top];
        let now = owner.spot(from, &book.samples[0]);
        if !is_late() {
            let trail = match now.inside && reach == [0.; 2] && is_lazy() {
                true => Vec::new(),
                false => book.trace(&owner, now, reach),
            };
            owner.painted = trail.iter().any(|spot| spot.inside);
            book.trail.push(trail);
        }
        owner.painted |= book.is_part || now.inside;
        owner.ahead = !now.visited;
        (owner.gone, owner.came) = (owner.ahead, now.inside);
        let answer = u32::from(owner.painted) | u32::from(now.inside) << 1;
        book.owners.push(owner);
        book.spots.push(now);
        book.open.push(book.owners.len() - 1);
        book.note(count as usize);
        answer
    })
}

#[ffi_export]
pub fn loom_flight_enter(x: f64, y: f64, across: f64, down: f64, wide: f64, high: f64, margin: f64, flags: u32, count: u32) -> u32 {
    enter([x, y], Leg::new([across, down], [across, down], 0), Leg::new([wide, high], [wide, high], 0), margin, flags, count)
}

#[ffi_export]
pub fn loom_flight_fly(
    x: f64, y: f64, across: f64, down: f64, to_across: f64, to_down: f64, wide: f64, high: f64, to_wide: f64, to_high: f64, margin: f64,
    center: u32, size: u32, flags: u32, count: u32,
) -> u32 {
    enter([x, y], Leg::new([across, down], [to_across, to_down], center), Leg::new([wide, high], [to_wide, to_high], size), margin, flags, count)
}

#[ffi_export]
pub fn loom_flight_await(
    id: u32, wish: u32, later: u32, placed: bool, x: f32, y: f32, w: f32, h: f32, a: f32, b: f32, c: f32, d: f32, opacity: f32, grows: f32, fills: bool, tint: u32, count: u32,
) {
    BOOK.with_borrow_mut(|book| {
        let after = book.marks.len().saturating_sub(1);
        let numbers = [x, y, w, h, a, b, c, d, opacity, grows, f32::from(u8::from(fills))];
        book.waits.push(Wait { id, wish, later, placed, owner: book.open.last().copied(), at: count as usize, after, numbers, tint });
    });
}

#[ffi_export]
pub fn loom_flight_postpone(count: u32) {
    let clip = stage::clip();
    BOOK.with_borrow_mut(|book| {
        let Some(&owner) = book.open.last().filter(|_| !book.is_part) else { return };
        book.owners[owner].later = Some(book.laters.len());
        book.laters.push(Some(Later { owner, at: count as usize, after: book.marks.len() - 1, cut: book.cut.last().copied(), clip }));
    });
}

#[ffi_export]
pub fn loom_flight_late(paint: extern "C" fn(u32, u32)) {
    LATE.set(Some(paint));
}

fn emptied<T>(mut list: Vec<T>) -> Vec<T> {
    list.clear();
    list
}

fn is_late() -> bool {
    static IS_ON: std::sync::LazyLock<bool> = std::sync::LazyLock::new(|| std::env::var_os("LOOM_FLIGHT_LATE").is_some());
    *IS_ON
}

fn keeps_rows() -> bool {
    static IS_ON: std::sync::LazyLock<bool> = std::sync::LazyLock::new(|| std::env::var_os("LOOM_FLIGHT_ROWS").is_some());
    *IS_ON
}

pub fn begin_row(at: usize) {
    BOOK.with_borrow_mut(|book| book.begin_row(at));
}

pub fn end_row(at: usize) -> bool {
    BOOK.with_borrow_mut(|book| book.end_row(at))
}

pub fn row(key: [usize; 2], is_still: bool) -> Option<std::ops::Range<usize>> {
    BOOK.with_borrow(|book| Some(book.last.as_ref()?.row(key, is_still)?.items.clone()))
}

pub fn copy_row(key: [usize; 2], by: [f32; 2], at: usize) {
    BOOK.with_borrow_mut(|book| {
        let Some(last) = book.last.take() else { return };
        if let Some(row) = last.row(key, by == [0.; 2]) {
            book.copy(&last, row, by.map(f64::from), at);
        }
        book.last = Some(last);
    });
}

#[ffi_export]
pub fn loom_flight_owners() -> u32 {
    BOOK.with_borrow(|book| book.owners.len() as u32)
}

#[ffi_export]
pub fn loom_flight_view(mut sides: c_slice::Mut<'_, f64>) {
    BOOK.with_borrow(|book| {
        let view = book.open.last().map_or_else(|| book.root().view, |&owner| book.spots[owner].view);
        sides.copy_from_slice(&view);
    });
}

fn paint_late(index: usize) -> Result<(), char> {
    let paint = LATE.get().ok_or('e')?;
    let held = BOOK.with_borrow_mut(|book| book.resume(index)).ok_or('e')?;
    BINDS.set(true);
    let owner = held.part.parent.map_or(0, |owner| owner as u32);
    let part = stage::part(held.part.clip, || paint(index as u32, owner));
    BINDS.set(false);
    BOOK.with_borrow_mut(|book| book.settle(held, part)).map(drop)
}

#[ffi_export]
pub fn loom_flight_begin(count: u32) {
    BOOK.with_borrow_mut(|book| book.begun.push([count as usize, book.marks.len(), book.owners.len()]));
}

#[ffi_export]
pub fn loom_flight_end(rests: bool, count: u32) {
    let clip = if rests { stage::clip() } else { Bounds::default() };
    BOOK.with_borrow_mut(|book| {
        let Some([at, first, owner]) = book.begun.pop().filter(|_| rests) else { return };
        book.parts.iter_mut().filter(|part| part.as_ref().is_some_and(|part| part.first >= first)).for_each(|part| *part = None);
        let (parent, cut) = (book.open.last().copied(), book.cut.last().copied());
        book.parts.push(Some(Part { at, items: count as usize - at, first, marks: book.marks.len() - first, owners: owner..book.owners.len(), parent, cut, clip }));
    });
}

#[ffi_export]
pub fn loom_flight_again(paint: extern "C" fn(u32, f64) -> bool) {
    AGAIN.set(Some(paint));
}

fn paint_again(index: usize, time: f64) -> Result<bool, char> {
    let paint = AGAIN.get().ok_or('o')?;
    let held = BOOK.with_borrow_mut(|book| book.parts[index].take().map(|part| book.hold(part))).ok_or('o')?;
    let mut rests = false;
    BINDS.set(true);
    let frame = stage::part(held.part.clip, || rests = paint(index as u32, time));
    BINDS.set(false);
    BOOK.with_borrow_mut(|book| {
        let part = book.settle(held, frame)?;
        book.parts[index] = rests.then_some(part);
        Ok(rests)
    })
}

fn is_lazy() -> bool {
    static IS_ON: std::sync::LazyLock<bool> = std::sync::LazyLock::new(|| std::env::var_os("LOOM_FLIGHT_LAZY").is_some());
    *IS_ON
}

pub fn splices() -> bool {
    static IS_ON: std::sync::LazyLock<bool> = std::sync::LazyLock::new(|| std::env::var_os("LOOM_FLIGHT_SPLICE").is_some());
    flight::mode() == 5 && *IS_ON
}

pub fn shown(id: u32, is_first: bool) {
    if splices() {
        FRESH.with_borrow_mut(|fresh| fresh.push((id, is_first)));
        JUST.set(true);
    }
}

pub fn takes_photo() -> bool {
    JUST.take()
}

pub fn has_photo() -> bool {
    FRESH.with_borrow(|fresh| !fresh.is_empty())
}

#[ffi_export]
pub fn loom_flight_count() -> u32 {
    stage::count()
}

#[ffi_export]
pub fn loom_flight_leave(count: u32) {
    BOOK.with_borrow_mut(|book| {
        book.open.pop();
        book.note(count as usize);
    });
}

impl Owner {
    fn fate(&self) -> [bool; 2] {
        [self.came, self.gone && !self.ahead]
    }
}

#[ffi_export]
pub fn loom_flight_fate(owner: u32) -> u32 {
    BOOK.with_borrow(|book| {
        let fate = book.owners.get(owner as usize).map(Owner::fate).or_else(|| book.before.get(owner as usize).copied().filter(|_| book.owners.is_empty()));
        fate.map_or(0, |[came, gone]| u32::from(came) | u32::from(gone) << 1)
    })
}

#[ffi_export]
pub fn loom_flight_asks() {
    BOOK.with_borrow_mut(|book| {
        if let Some(&owner) = book.open.last() {
            book.owners[owner].asks = true;
        }
    });
}

pub fn is_ahead() -> bool {
    binds() && BOOK.with_borrow(|book| book.open.last().is_some_and(|&owner| !book.spots[owner].inside))
}

pub fn photo(photo: media::Photo) {
    BOOK.with_borrow_mut(|book| {
        if let Some(&owner) = book.open.last() {
            book.photos.push((owner, photo));
        }
    });
}

pub fn keep_photos() {
    BOOK.with_borrow(|book| media::keep(book.photos.iter().filter(|(owner, _)| book.seen[*owner]).map(|(_, photo)| photo)));
}

#[ffi_export]
pub fn loom_flight_fade(item: u32) {
    BOOK.with_borrow_mut(|book| book.fades.push(item as usize));
}

#[ffi_export]
pub fn loom_flight_until(time: f64) {
    BOOK.with_borrow_mut(|book| book.until = Some(book.until.map_or(time, |until| until.min(time))));
}

#[ffi_export]
pub fn loom_flight_hold(why: u32) {
    let why = char::from_u32(why).unwrap_or('?');
    BOOK.with_borrow_mut(|book| {
        book.why = book.why.or(Some(why));
        if !book.all.contains(why) {
            book.all.push(why);
        }
    });
}

#[ffi_export]
pub fn loom_flight_refuse(why: u32) {
    if ASKED.get() != 'n' {
        ASKED.set(char::from_u32(why).unwrap_or('?'));
    }
}

#[ffi_export]
pub fn loom_flight_close(progress: extern "C" fn(f64, *mut f64, u32) -> bool) {
    if PROGRESS.replace(Some(progress)).is_none() {
        eprintln!("places: open");
    }
}

#[ffi_export]
pub fn loom_flight_ask(ask: extern "C" fn(u32) -> u32) {
    ASK.set(Some(ask));
}

#[ffi_export]
pub fn loom_flight_reach(up: f64, down: f64) {
    REACH.set([up, down]);
}

#[ffi_export]
pub fn loom_flight_slide(owner: u32, by: f64, knob: u32, knob_by: f64, at: f64) {
    BOOK.with_borrow_mut(|book| {
        book.owners[owner as usize].shift[1] += by;
        book.owners[knob as usize].shift[1] += knob_by;
        book.asked += 1;
        book.bar = Some(at);
    });
    WHEEL.set(true);
}

#[ffi_export]
pub fn loom_flight_shift(owner: u32, by: f64) {
    BOOK.with_borrow_mut(|book| book.owners[owner as usize].shift[1] += by);
}

#[ffi_export]
pub fn loom_flight_slid() -> u32 {
    BOOK.with_borrow(|book| if book.owners.is_empty() { book.slid_before } else { book.slid })
}

pub fn has_wheel() -> bool {
    WHEEL.get()
}

pub fn next() -> Option<Option<f64>> {
    NEXT.take()
}

pub fn binds() -> bool {
    BINDS.get()
}

pub fn begin(view: Bounds<Pixels>) -> stage::Scene {
    BINDS.set(flight::mode() == 5);
    let mut base = stage::Scene::default();
    if binds() {
        FRESH.take();
        WHEEL.set(false);
        BOOK.with_borrow_mut(|book| {
            let ahead = book.owners.iter().zip(&book.spots).filter(|(owner, spot)| owner.painted && !spot.inside);
            let (met, missed): (Vec<_>, Vec<_>) = ahead.partition(|(owner, _)| owner.came);
            if !met.is_empty() || !missed.is_empty() {
                AHEAD.with_borrow_mut(|all| all.push_str(&format!(" {}:{}/{}", TICK.get(), met.len(), missed.len())));
            }
            let before = book.owners.iter().map(Owner::fate).collect();
            let mut old = std::mem::take(book);
            let slid_before = old.slid;
            let last = keeps_rows().then(|| {
                base = std::mem::take(&mut old.base);
                let spare = old.last.take().map_or_else(Book::default, |last| *last);
                Box::new(std::mem::replace(&mut old, spare))
            });
            *book = Book {
                view,
                before,
                slid_before,
                last,
                rows: emptied(old.rows),
                laters: emptied(old.laters),
                photos: emptied(old.photos),
                waits: emptied(old.waits),
                owners: emptied(old.owners),
                spots: emptied(old.spots),
                clips: emptied(old.clips),
                marks: emptied(old.marks),
                open: emptied(old.open),
                cut: emptied(old.cut),
                samples: vec![Vec::new(); if is_late() { 1 } else { SAMPLES }],
                ..Book::default()
            };
        });
    }
    base
}

pub fn push(clip: Bounds<Pixels>, count: usize) {
    BOOK.with_borrow_mut(|book| {
        let owner = book.open.last().copied();
        let edges = owner.map_or([0.; 4], |owner| book.spots[owner].edges);
        let own = sides(&clip);
        let parent = book.cut.last().copied();
        book.clips.push(Clip { parent, owner, off: std::array::from_fn(|i| tidy(own[i] - edges[i], own[i])) });
        book.cut.push(book.clips.len() - 1);
        book.note(count);
    });
}

pub fn pop(count: usize) {
    BOOK.with_borrow_mut(|book| {
        book.cut.pop();
        book.note(count);
    });
}

fn because(why: char) {
    WHYS.with_borrow_mut(|whys| {
        let at = (TICK.get() + WARM) as usize;
        while whys.len() < at {
            whys.push('-');
        }
        if whys.len() == at {
            whys.push(why);
        }
    });
}

pub fn bound(scene: stage::Scene) -> stage::Scene {
    if !BINDS.take() {
        return scene;
    }
    BOOK.with_borrow_mut(|book| {
        book.base = scene.clone();
        book.has_moved = true;
        if is_late() {
            if book.why.is_none() && !book.is_plain() {
                book.why = Some('s');
            }
            return scene;
        }
        let progress = book.samples.first().cloned().unwrap_or_default();
        match book.spots(&progress).and_then(|spots| book.scene(&spots, &[], true)) {
            Ok(made) => {
                if book.why.is_none() && !book.is_plain() {
                    book.why = Some('s');
                }
                made
            }
            Err(why) => {
                book.why = Some(why.to_ascii_uppercase());
                scene
            }
        }
    })
}

fn moves(time: f64, progress: Progress) -> Result<stage::Scene, char> {
    let (mut spots, now, inks, due, parts, flies, wheel) = BOOK.with_borrow_mut(|book| {
        if let Some(why) = book.why {
            return Err(why);
        }
        if book.until.is_some_and(|until| time >= until - 1e-6) {
            return Err('w');
        }
        let fresh = FRESH.take();
        let mut now = vec![0.; book.paces + book.fades.len()];
        let wheel = WHEEL.take();
        let flies = progress(time, now.as_mut_ptr(), now.len() as u32);
        let ends = book.has_moved && AGAIN.get().is_some();
        if !flies && !wheel && !ends && !(now.is_empty() && !fresh.is_empty()) {
            return Err('p');
        }
        for (id, is_first) in fresh {
            book.fill(id, is_first, time)?;
        }
        let inks = now.split_off(book.paces);
        let spots = book.spots(&now)?;
        let (due, parts) = (book.due(&spots), book.shown(&spots));
        Ok((spots, now, inks, due, parts, flies, wheel))
    })?;
    due.into_iter().try_for_each(paint_late)?;
    let mut rests = false;
    for part in parts {
        rests |= paint_again(part, time)?;
    }
    BOOK.with_borrow_mut(|book| {
        book.has_moved = flies || rests;
        let bar = book.bar.map(|at| time - at).filter(|age| *age < 0.9).map(|age| time + (0.9 - age));
        NEXT.set(match AGAIN.get() {
            Some(_) if rests => Some(Some(time)),
            Some(_) => (!flies).then(|| bar.into_iter().chain(book.until).reduce(f64::min)),
            None => (!flies && wheel).then_some(bar),
        });
    });
    let coming = BOOK.with_borrow(|book| -> Result<Vec<Ask>, char> {
        book.follow(&mut spots, &now)?;
        Ok(book.coming(&spots, &now))
    })?;
    if let Some(ask) = ASK.get() {
        for one in coming {
            let id = ask(one.wish);
            BOOK.with_borrow_mut(|book| book.meet(one, id, time))?;
        }
        FRESH.take();
        JUST.set(false);
    }
    BOOK.with_borrow_mut(|book| {
        if super::apart::twice() {
            std::hint::black_box(book.scene(&spots, &inks, true).is_ok());
        }
        book.scene(&spots, &inks, false)
    })
}

pub fn moved(time: f64) -> Option<stage::Scene> {
    let made = moves(time, PROGRESS.get()?);
    because(made.as_ref().err().copied().unwrap_or('m'));
    if let Err(why) = made {
        let all = BOOK.with_borrow(|book| if book.all.is_empty() { why.to_string() } else { book.all.clone() });
        ALL.with_borrow_mut(|steps| steps.push((TICK.get(), all)));
    }
    made.ok()
}

pub fn asked() {
    if flight::mode() == 5 {
        because(match ASKED.take() {
            '-' | '\0' => 'n',
            why => why,
        });
    }
}

pub fn ticked() {
    JUST.set(false);
    TICK.set(TICK.get() + 1);
    if std::env::var_os("LOOM_GLYPH_LOG").is_some() {
        eprintln!("step {}", TICK.get());
    }
    if TICK.get() == LAST {
        let (owners, items) = BOOK.with_borrow(|book| (book.owners.len(), book.base.len()));
        WHYS.with_borrow(|whys| eprintln!("places: {owners} owners {items} shapes; from step 0: {}", whys.get(WARM as usize..).unwrap_or(whys)));
        ALL.with_borrow(|steps| eprintln!("every reason: {}", steps.iter().map(|(step, all)| format!("{step}:{all}")).collect::<Vec<_>>().join(" ")));
        AHEAD.with_borrow(|all| eprintln!("ahead, up to the drawn step: came in / never did:{all}"));
    }
    let shoots = SHOTS.with_borrow_mut(|shots| {
        if shots.is_none()
            && let Ok(path) = std::env::var("LOOM_FLIGHT_SHOTS")
        {
            let (list, path) = path.split_once(':').unwrap();
            let file = |end: &str| std::fs::File::create(format!("{path}.{end}")).unwrap();
            *shots = Some(Shots { ticks: list.split(',').map(|v| v.parse().unwrap()).collect(), sums: file("sums"), items: file("items"), tiles: file("tiles"), path: path.to_owned() });
        }
        shots.is_some()
    });
    if shoots && TICK.get() < LAST && std::env::var_os("LOOM_FLIGHT_PHOTOS").is_none() {
        std::thread::sleep(PHOTOS);
    }
}

pub fn list(scene: &stage::Scene) {
    let tick = TICK.get();
    SHOTS.with_borrow_mut(|shots| {
        let Some(shots) = shots.as_mut().filter(|_| tick < LAST) else { return };
        let rows = scene.numbers();
        let mut bytes: Vec<u8> = [tick, rows.len() as i32].iter().flat_map(|v| v.to_le_bytes()).collect();
        for (kind, numbers) in rows {
            bytes.extend((kind as u32 & 15).to_le_bytes());
            bytes.extend(numbers.iter().flat_map(|v| v.to_le_bytes()));
        }
        shots.items.write_all(&bytes).unwrap();
    });
}

pub fn shoot(scene: &Scene, pane: &dyn PlatformWindow) {
    let tick = TICK.get();
    if tick >= LAST {
        return;
    }
    SHOTS.with_borrow_mut(|shots| {
        let Some(shots) = shots else { return };
        let Ok(picture) = pane.render_to_image(scene) else { return };
        let sum = picture.as_bytes().iter().fold(0xcbf2_9ce4_8422_2325u64, |sum, byte| (sum ^ u64::from(*byte)).wrapping_mul(0x100_0000_01b3));
        writeln!(shots.sums, "{tick} {sum:016x} {} {} {}", scene.len(), picture.size().width.0, picture.size().height.0).unwrap();
        for sprite in &scene.polychrome_sprites {
            let (on, tile) = (sprite.bounds, sprite.tile);
            let [x, y, w, h] = [on.origin.x, on.origin.y, on.size.width, on.size.height].map(|v| v.as_f32());
            let [u, v, across, down] = [tile.bounds.origin.x, tile.bounds.origin.y, tile.bounds.size.width, tile.bounds.size.height].map(|v| v.0);
            writeln!(shots.tiles, "{tick} {x} {y} {w} {h} {} {u} {v} {across} {down}", tile.texture_id.index).unwrap();
        }
        if shots.ticks.contains(&tick) {
            std::fs::write(format!("{}.{tick}", shots.path), picture.as_bytes()).unwrap();
        }
    });
}
