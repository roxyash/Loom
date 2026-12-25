use super::stage;
use safer_ffi::prelude::*;
use gpui::{Bounds, ContentMask, Corners, DrawOutcome, Pixels, PlatformWindow, ScaledPixels, Scene, point, px, size};
use std::cell::{Cell, RefCell};

#[derive(Clone, Copy)]
struct Edges {
    at: [f32; 4],
    first: [f32; 4],
    second: [f32; 4],
}

#[derive(Clone, Copy)]
struct Shape {
    own: Edges,
    clip: Edges,
    radii: [f32; 3],
}

#[derive(Default)]
struct Plan {
    quads: Vec<Shape>,
    pictures: Vec<Shape>,
    letters: Vec<Shape>,
    fine: Vec<Shape>,
    shadows: Vec<Shape>,
    began: f64,
}

thread_local! {
    static PLAN: RefCell<Option<Plan>> = const { RefCell::new(None) };
    static MODE: Cell<Option<u32>> = const { Cell::new(None) };
    static NOTES: RefCell<String> = const { RefCell::new(String::new()) };
    static OWN: RefCell<Option<Scene>> = const { RefCell::new(None) };
    static MOVED: Cell<bool> = const { Cell::new(false) };
    static ASKED: Cell<bool> = const { Cell::new(true) };
    static SPARE: RefCell<Scene> = RefCell::default();
    static BOXES: RefCell<Vec<f32>> = const { RefCell::new(Vec::new()) };
    static PLACES: RefCell<Vec<f32>> = const { RefCell::new(Vec::new()) };
    static BOUND: Cell<Option<Bound>> = const { Cell::new(None) };
    static SHARE: Cell<[usize; 5]> = const { Cell::new([0; 5]) };
    static ENDS: Cell<f64> = const { Cell::new(f64::MIN) };
}

const NOTED: usize = 285;
const FLIGHT: f64 = 0.5;

#[derive(Clone, Copy)]
pub struct Bound {
    known: usize,
    fresh: usize,
    pub changes: bool,
}

#[ffi_export]
pub fn loom_flight_bind(boxes: c_slice::Ref<'_, f32>, known: u32, fresh: u32, changes: bool) {
    BOXES.with_borrow_mut(|own| {
        own.clear();
        own.extend_from_slice(&boxes);
    });
    BOUND.set(Some(Bound { known: known as usize, fresh: fresh as usize, changes }));
}

pub fn flying(time: f64) -> bool {
    mode() == 4 && time < ENDS.get()
}

pub fn only_moves(time: f64) -> bool {
    let Some(bound) = BOUND.get() else { return false };
    if bound.changes {
        ENDS.set(time + FLIGHT);
    }
    !bound.changes && bound.fresh == 0 && OWN.with_borrow(|own| own.is_some())
}

fn join(new: &Scene, own: &mut Scene, bound: Bound) {
    let lens = [new.quads.len(), new.polychrome_sprites.len(), new.monochrome_sprites.len(), new.subpixel_sprites.len(), new.shadows.len()];
    if bound.known == 0 {
        SHARE.set(lens.map(|len| len / bound.fresh.max(1)));
    }
    let share = SHARE.get();
    SPARE.with_borrow_mut(|spare| {
        spare.clear();
        for tile in 0..bound.known {
            let part = |lane: usize| tile * share[lane]..(tile + 1) * share[lane];
            own.shadows.get(part(4)).into_iter().flatten().for_each(|s| spare.insert_primitive(*s));
            own.quads.get(part(0)).into_iter().flatten().for_each(|s| spare.insert_primitive(*s));
            own.monochrome_sprites.get(part(2)).into_iter().flatten().for_each(|s| spare.insert_primitive(*s));
            own.subpixel_sprites.get(part(3)).into_iter().flatten().for_each(|s| spare.insert_primitive(*s));
            own.polychrome_sprites.get(part(1)).into_iter().flatten().for_each(|s| spare.insert_primitive(*s));
        }
        new.shadows.iter().for_each(|s| spare.insert_primitive(*s));
        new.quads.iter().for_each(|s| spare.insert_primitive(*s));
        new.monochrome_sprites.iter().for_each(|s| spare.insert_primitive(*s));
        new.subpixel_sprites.iter().for_each(|s| spare.insert_primitive(*s));
        new.polychrome_sprites.iter().for_each(|s| spare.insert_primitive(*s));
        new.paths.iter().for_each(|s| spare.insert_primitive(s.clone()));
        new.customs.iter().for_each(|s| spare.insert_primitive(s.clone()));
        spare.finish();
        eprintln!("join known {} fresh {} painted {} kept {} joined {}", bound.known, bound.fresh, new.len(), own.len(), spare.len());
        std::mem::swap(own, spare);
    });
}

fn evaluate(p: f32) {
    BOXES.with_borrow(|boxes| {
        PLACES.with_borrow_mut(|places| {
            places.clear();
            places.extend(boxes.chunks_exact(6).flat_map(|b| [b[0] * p, b[1] * p, b[2] * p + 1., b[3] * p + 1., b[4] * p, b[5] * p]));
            std::hint::black_box(places.as_slice());
        });
    });
}

pub fn mode() -> u32 {
    MODE.get().unwrap_or_else(|| {
        let mode = std::env::var("LOOM_FLIGHT").ok().and_then(|v| v.parse().ok()).unwrap_or(0);
        MODE.set(Some(mode));
        mode
    })
}

#[inline(never)]
pub fn loom_flight_mark(frame: u32) {
    std::hint::black_box(frame);
}

pub fn note(kind: char) {
    NOTES.with_borrow_mut(|notes| {
        if notes.len() >= NOTED {
            return;
        }
        notes.push(kind);
        if notes.len() == NOTED
            && let Ok(path) = std::env::var("LOOM_FLIGHT_LOG")
        {
            let counts = PLAN.with_borrow(|plan| plan.as_ref().map(|p| [p.quads.len(), p.pictures.len(), p.letters.len(), p.fine.len(), p.shadows.len()]));
            let _ = std::fs::write(path, format!("{notes}\n{counts:?}\n"));
        }
    });
}

pub fn drop_plan() {
    if mode() > 0 {
        PLAN.set(None);
    }
}

impl Edges {
    fn new(b: &Bounds<ScaledPixels>, scale: f32, number: usize, moves: bool) -> Self {
        let at = [b.left(), b.top(), b.right(), b.bottom()].map(|v| v.as_f32() / scale);
        if !moves {
            return Self { at, first: [0.; 4], second: [0.; 4] };
        }
        let (x, y) = ((number % 7) as f32 * 2.3 - 6.9, (number % 5) as f32 * 3.1 - 6.2);
        Self { at, first: [x, y, x * 0.8, y * 0.9], second: [0.31, 0.17, 0.44, 0.23] }
    }

    #[inline]
    fn now(&self, p: f32, q: f32) -> [f32; 4] {
        std::array::from_fn(|i| self.at[i] + self.first[i] * p + self.second[i] * q)
    }
}

#[inline]
fn placed([left, top, right, bottom]: [f32; 4], scale: f32) -> Bounds<ScaledPixels> {
    let bounds: Bounds<Pixels> = Bounds::new(point(px(left), px(top)), size(px((right - left).max(0.)), px((bottom - top).max(0.))));
    let bounds = stage::settled(stage::keep_thin(bounds, scale), scale);
    let edge = |v: Pixels| ScaledPixels(stage::snapped(v, scale));
    Bounds::from_corners(point(edge(bounds.left()), edge(bounds.top())), point(edge(bounds.right()), edge(bounds.bottom())))
}

#[inline]
fn covering([left, top, right, bottom]: [f32; 4], scale: f32) -> ContentMask<ScaledPixels> {
    let (left, top) = ((left * scale + 0.001).floor(), (top * scale + 0.001).floor());
    let (right, bottom) = ((right * scale - 0.001).ceil().max(left), (bottom * scale - 0.001).ceil().max(top));
    ContentMask { bounds: Bounds::from_corners(point(ScaledPixels(left), ScaledPixels(top)), point(ScaledPixels(right), ScaledPixels(bottom))) }
}

#[inline]
fn rounded(radii: [f32; 3], p: f32, q: f32, scale: f32, b: &Bounds<ScaledPixels>) -> Corners<ScaledPixels> {
    let most = b.size.width.as_f32().min(b.size.height.as_f32()) / 2.;
    Corners::all(ScaledPixels(((radii[0] + radii[1] * p + radii[2] * q) * scale).min(most).max(0.)))
}

fn spring(time: f64) -> f32 {
    let (stiffness, damping, mass) = (631.65f64, 42.7f64, 1.0f64);
    let w0 = (stiffness / mass).sqrt();
    let zeta = damping / (2. * (stiffness * mass).sqrt());
    if time <= 0. {
        return 0.;
    }
    let wd = w0 * (1. - zeta * zeta).max(0.0001).sqrt();
    (1. - (-zeta * w0 * time).exp() * ((wd * time).cos() + zeta * w0 / wd * (wd * time).sin())) as f32
}

fn ease(time: f64) -> f32 {
    let x = (time / 0.3).clamp(0., 1.);
    (x * x * (3. - 2. * x)) as f32
}

fn plan(scene: &Scene, scale: f32, began: f64) -> Plan {
    let shape = |number: usize, b: &Bounds<ScaledPixels>, mask: &ContentMask<ScaledPixels>, radius: f32| Shape {
        own: Edges::new(b, scale, number, true),
        clip: Edges::new(&mask.bounds, scale, number, false),
        radii: [radius / scale, 0.4, 0.1],
    };
    Plan {
        quads: scene.quads.iter().enumerate().map(|(i, q)| shape(i, &q.bounds, &q.content_mask, q.corner_radii.top_left.as_f32())).collect(),
        pictures: scene.polychrome_sprites.iter().enumerate().map(|(i, s)| shape(i, &s.bounds, &s.content_mask, s.corner_radii.top_left.as_f32())).collect(),
        letters: scene.monochrome_sprites.iter().enumerate().map(|(i, s)| shape(i, &s.bounds, &s.content_mask, 0.)).collect(),
        fine: scene.subpixel_sprites.iter().enumerate().map(|(i, s)| shape(i, &s.bounds, &s.content_mask, 0.)).collect(),
        shadows: scene.shadows.iter().enumerate().map(|(i, s)| shape(i, &s.bounds, &s.content_mask, s.corner_radii.top_left.as_f32())).collect(),
        began,
    }
}

fn spot(shape: &Shape, p: f32, q: f32, scale: f32, old: &Bounds<ScaledPixels>) -> Bounds<ScaledPixels> {
    let [left, top, ..] = shape.own.now(p, q);
    let quarter = (left * scale * 4.).round() / 4.;
    let origin = point(ScaledPixels(quarter.floor()), ScaledPixels(stage::snapped(px(top), scale)));
    Bounds { origin, size: old.size }
}

pub fn copy(from: &Scene, to: &mut Scene) {
    to.shadows.clone_from(&from.shadows);
    to.quads.clone_from(&from.quads);
    to.paths.clone_from(&from.paths);
    to.underlines.clone_from(&from.underlines);
    to.monochrome_sprites.clone_from(&from.monochrome_sprites);
    to.subpixel_sprites.clone_from(&from.subpixel_sprites);
    to.polychrome_sprites.clone_from(&from.polychrome_sprites);
    to.customs.clone_from(&from.customs);
    to.surfaces.clone_from(&from.surfaces);
    to.native_views.clone_from(&from.native_views);
}

pub fn awaits(asked: bool) -> bool {
    ASKED.set(asked);
    asked || mode() < 5 && super::window::flies()
}

pub fn shown(scene: &Scene, required: bool, pane: &dyn PlatformWindow) -> DrawOutcome {
    if super::apart::on() {
        return if super::apart::running() {
            DrawOutcome::Presented
        } else if required {
            pane.draw(scene)
        } else {
            pane.draw_if_changed(scene)
        };
    }
    if mode() == 8 {
        let outcome = if required { pane.draw(scene) } else { pane.draw_if_changed(scene) };
        super::apart::finished(super::apart::began());
        return outcome;
    }
    if mode() >= 5 {
        super::places::shoot(scene, pane);
        let outcome = if required { pane.draw(scene) } else { pane.draw_if_changed(scene) };
        super::apart::finished(super::apart::began());
        return outcome;
    }
    if mode() == 3 {
        super::check::shown(scene, pane);
        return pane.draw(scene);
    }
    OWN.with_borrow_mut(|own| {
        let own = own.get_or_insert_default();
        let moved = MOVED.take();
        if !moved && mode() == 4 && let Some(bound) = BOUND.take() {
            join(scene, own, bound);
            return pane.draw(own);
        }
        if !moved && mode() == 4 {
            return pane.draw(own);
        }
        if !moved {
            copy(scene, own);
            return if required && ASKED.get() { pane.draw(scene) } else { pane.draw_if_changed(scene) };
        }
        pane.draw(own)
    })
}

pub fn steer_own(scale: f32, time: f64) {
    OWN.with_borrow_mut(|own| {
        if let Some(own) = own {
            steer(own, scale, time);
            MOVED.set(true);
        }
    });
}

pub fn steer(scene: &mut Scene, scale: f32, time: f64) {
    PLAN.with_borrow_mut(|held| {
        let plan = held.get_or_insert_with(|| plan(scene, scale, time));
        let (p, q) = (spring(time - plan.began), ease(time - plan.began));
        if mode() == 4 {
            evaluate(p);
        }
        for (quad, shape) in scene.quads.iter_mut().zip(&plan.quads) {
            quad.bounds = placed(shape.own.now(p, q), scale);
            quad.content_mask = covering(shape.clip.now(p, q), scale);
            quad.corner_radii = rounded(shape.radii, p, q, scale, &quad.bounds);
        }
        for (sprite, shape) in scene.polychrome_sprites.iter_mut().zip(&plan.pictures) {
            sprite.bounds = placed(shape.own.now(p, q), scale);
            sprite.content_mask = covering(shape.clip.now(p, q), scale);
            sprite.corner_radii = rounded(shape.radii, p, q, scale, &sprite.bounds);
        }
        for (sprite, shape) in scene.monochrome_sprites.iter_mut().zip(&plan.letters) {
            sprite.bounds = spot(shape, p, q, scale, &sprite.bounds);
            sprite.content_mask = covering(shape.clip.now(p, q), scale);
        }
        for (sprite, shape) in scene.subpixel_sprites.iter_mut().zip(&plan.fine) {
            sprite.bounds = spot(shape, p, q, scale, &sprite.bounds);
            sprite.content_mask = covering(shape.clip.now(p, q), scale);
        }
        for (shadow, shape) in scene.shadows.iter_mut().zip(&plan.shadows) {
            shadow.bounds = placed(shape.own.now(p, q), scale);
            shadow.content_mask = covering(shape.clip.now(p, q), scale);
        }
    });
}
