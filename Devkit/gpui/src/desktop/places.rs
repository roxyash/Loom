use super::{flight, stage};
use gpui::{Bounds, Pixels, PlatformWindow, Scene};
use safer_ffi::prelude::*;
use std::cell::{Cell, RefCell};
use std::io::Write;

const WARM: i32 = 30;
const LAST: i32 = 245;
const PHOTOS: std::time::Duration = std::time::Duration::from_millis(300);

type Edges = [f64; 4];

#[derive(Clone, Copy)]
struct Leg {
    from: [f64; 2],
    to: [f64; 2],
    pace: Option<usize>,
}

impl Leg {
    fn new(numbers: &[f64]) -> Self {
        let pace = (numbers[4] >= 0.).then_some(numbers[4] as usize);
        Self { from: [numbers[0], numbers[1]], to: [numbers[2], numbers[3]], pace }
    }

    fn at(&self, progress: &[f64]) -> [f64; 2] {
        let Some(pace) = self.pace else { return self.to };
        std::array::from_fn(|i| self.from[i] + (self.to[i] - self.from[i]) * progress[pace])
    }
}

struct Owner {
    parent: Option<usize>,
    shift: [f64; 2],
    center: Leg,
    size: Leg,
}

impl Owner {
    fn local(&self, progress: &[f64]) -> Edges {
        let ([x, y], [w, h]) = (self.center.at(progress), self.size.at(progress));
        [x - w / 2., y - h / 2., w, h]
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

#[derive(Default)]
struct Book {
    owners: Vec<Owner>,
    clips: Vec<Clip>,
    marks: Vec<Mark>,
    boxes: Vec<Edges>,
    progress: Vec<f64>,
    open: Vec<usize>,
    cut: Vec<usize>,
    view: Bounds<Pixels>,
    base: stage::Scene,
    is_whole: bool,
}

type Progress = extern "C" fn(f64, *mut f64, u32) -> bool;

thread_local! {
    static BOOK: RefCell<Book> = RefCell::default();
    static PROGRESS: Cell<Option<Progress>> = const { Cell::new(None) };
    static BINDS: Cell<bool> = const { Cell::new(false) };
    static TICK: Cell<i32> = const { Cell::new(-WARM) };
    static SHOTS: RefCell<Option<(Vec<i32>, std::fs::File, String)>> = const { RefCell::new(None) };
    static DONE: Cell<[u32; 3]> = const { Cell::new([0; 3]) };
}

fn sum(edges: Edges, off: Edges) -> Edges {
    std::array::from_fn(|i| edges[i] + off[i])
}

fn less(edges: Edges, other: Edges) -> Edges {
    std::array::from_fn(|i| edges[i] - other[i])
}

fn area([left, top, right, bottom]: Edges) -> Bounds<Pixels> {
    stage::rect(left as f32, top as f32, (right - left) as f32, (bottom - top) as f32)
}

impl Book {
    fn note(&mut self, first: usize) {
        self.marks.push(Mark { first, owner: self.open.last().copied(), clip: self.cut.last().copied() });
    }

    fn boxes(&self, progress: &[f64]) -> Vec<Edges> {
        let mut made: Vec<Edges> = Vec::with_capacity(self.owners.len());
        for owner in &self.owners {
            let [x, y, w, h] = owner.local(progress);
            let from = owner.parent.map_or([0.; 2], |parent| [made[parent][0], made[parent][1]]);
            let (left, top) = (from[0] + owner.shift[0] + x, from[1] + owner.shift[1] + y);
            made.push([left, top, left + w, top + h]);
        }
        made
    }

    fn scene(&self, progress: &[f64]) -> Option<stage::Scene> {
        let boxes = self.boxes(progress);
        let mut clips: Vec<Bounds<Pixels>> = Vec::with_capacity(self.clips.len());
        for clip in &self.clips {
            let outer = clip.parent.map_or(self.view, |parent| clips[parent]);
            clips.push(outer.intersect(&area(sum(clip.owner.map_or([0.; 4], |owner| boxes[owner]), clip.off))));
        }
        let mut next = 0;
        let mut mark = &Mark { first: 0, owner: None, clip: None };
        self.base.moved(|item| {
            while next < self.marks.len() && self.marks[next].first <= item {
                mark = &self.marks[next];
                next += 1;
            }
            let zero = [0.; 4];
            let (now, then) = mark.owner.map_or((zero, zero), |owner| (self.boxes[owner], boxes[owner]));
            (mark.clip.map_or(self.view, |clip| clips[clip]), now, then)
        })
    }
}

#[ffi_export]
pub fn loom_flight_enter(numbers: c_slice::Ref<'_, f64>, count: u32) {
    BOOK.with_borrow_mut(|book| {
        let [x, y] = [numbers[0], numbers[1]];
        let (center, size) = (Leg::new(&numbers[2..7]), Leg::new(&numbers[7..12]));
        for (leg, now) in [(&center, numbers[12]), (&size, numbers[13])] {
            if let Some(pace) = leg.pace {
                book.progress.resize(book.progress.len().max(pace + 1), 0.);
                book.progress[pace] = now;
            }
        }
        let parent = book.open.last().copied();
        let mut owner = Owner { parent, shift: [0.; 2], center, size };
        let [left, top, w, h] = owner.local(&book.progress);
        let from = parent.map_or([0.; 4], |parent| book.boxes[parent]);
        owner.shift = [x - from[0] - left, y - from[1] - top];
        book.boxes.push([x, y, x + w, y + h]);
        book.owners.push(owner);
        book.open.push(book.owners.len() - 1);
        book.note(count as usize);
    });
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

#[ffi_export]
pub fn loom_flight_close(is_whole: bool, progress: extern "C" fn(f64, *mut f64, u32) -> bool) {
    PROGRESS.set(Some(progress));
    BOOK.with_borrow_mut(|book| book.is_whole = is_whole);
}

pub fn binds() -> bool {
    BINDS.get()
}

pub fn begin(view: Bounds<Pixels>) {
    BINDS.set(flight::mode() == 5);
    if binds() {
        BOOK.with_borrow_mut(|book| *book = Book { view, ..Book::default() });
    }
}

pub fn push(clip: Bounds<Pixels>, count: usize) {
    BOOK.with_borrow_mut(|book| {
        let owner = book.open.last().copied();
        let edges = [clip.left(), clip.top(), clip.right(), clip.bottom()].map(|v| f64::from(f32::from(v)));
        let off = less(edges, owner.map_or([0.; 4], |owner| book.boxes[owner]));
        let parent = book.cut.last().copied();
        book.clips.push(Clip { parent, owner, off });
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

fn done(which: usize) {
    let mut all = DONE.get();
    all[which] += 1;
    DONE.set(all);
}

pub fn bound(scene: stage::Scene) -> stage::Scene {
    if !BINDS.take() {
        return scene;
    }
    BOOK.with_borrow_mut(|book| {
        book.base = scene.clone();
        match book.scene(&book.progress) {
            Some(made) => {
                done(0);
                made
            }
            None => {
                done(2);
                book.is_whole = false;
                scene
            }
        }
    })
}

pub fn moved(time: f64) -> Option<stage::Scene> {
    let progress = PROGRESS.get()?;
    BOOK.with_borrow(|book| {
        if !book.is_whole || book.progress.is_empty() {
            return None;
        }
        let mut now = vec![0.; book.progress.len()];
        if !progress(time, now.as_mut_ptr(), now.len() as u32) {
            return None;
        }
        done(1);
        book.scene(&now)
    })
}

pub fn ticked() {
    TICK.set(TICK.get() + 1);
    if std::env::var_os("LOOM_GLYPH_LOG").is_some() {
        eprintln!("step {}", TICK.get());
    }
    if TICK.get() == LAST {
        let [bound, moved, refused] = DONE.get();
        eprintln!("places: bound {bound} moved {moved} refused {refused}");
    }
    let shoots = SHOTS.with_borrow_mut(|shots| {
        if shots.is_none()
            && let Ok(path) = std::env::var("LOOM_FLIGHT_SHOTS")
        {
            let (list, path) = path.split_once(':').unwrap();
            let list = list.split(',').map(|v| v.parse().unwrap()).collect();
            *shots = Some((list, std::fs::File::create(format!("{path}.sums")).unwrap(), path.to_owned()));
        }
        shots.is_some()
    });
    if shoots && TICK.get() < LAST {
        std::thread::sleep(PHOTOS);
    }
}

pub fn shoot(scene: &Scene, pane: &dyn PlatformWindow) {
    let tick = TICK.get();
    if tick >= LAST {
        return;
    }
    SHOTS.with_borrow_mut(|shots| {
        let Some((list, sums, path)) = shots else { return };
        let Ok(picture) = pane.render_to_image(scene) else { return };
        let sum = picture.as_bytes().iter().fold(0xcbf2_9ce4_8422_2325u64, |sum, byte| (sum ^ u64::from(*byte)).wrapping_mul(0x100_0000_01b3));
        writeln!(sums, "{tick} {sum:016x} {} {} {}", scene.len(), picture.size().width.0, picture.size().height.0).unwrap();
        if list.contains(&tick) {
            std::fs::write(format!("{path}.{tick}"), picture.as_bytes()).unwrap();
        }
    });
}
