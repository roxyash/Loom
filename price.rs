use super::{Fill, Item, Shape, as_painted, keep_thin, settled};
use crate::desktop::media;
use gpui::{Bounds, Corners, Edges, Pixels, Size, point, px};
use std::{cell::{Cell, RefCell}, collections::HashMap, fs::File, io::{BufWriter, Write}, sync::OnceLock};

thread_local! {
    static VIEW: Cell<(f32, Size<Pixels>)> = Cell::new((1., Size::default()));
    static LOG: RefCell<Option<Option<BufWriter<File>>>> = const { RefCell::new(None) };
    static FRAME: Cell<u32> = const { Cell::new(0) };
}

fn left_out() -> &'static [String] {
    static KINDS: OnceLock<Vec<String>> = OnceLock::new();
    KINDS.get_or_init(|| std::env::var("LOOM_LEAVE").map(|kinds| kinds.split('+').map(str::to_owned).collect()).unwrap_or_default())
}

pub fn begin(scale: f32, view: Size<Pixels>) {
    VIEW.set((scale, view));
    FRAME.set(FRAME.get() + 1);
    LOG.with_borrow_mut(|log| {
        let log = log.get_or_insert_with(|| std::env::var("LOOM_PRICE").ok().and_then(|path| File::create(path).ok()).map(BufWriter::new));
        if let Some(log) = log {
            writeln!(log, "frame {} {} {} {}", FRAME.get(), scale, f32::from(view.width) * scale, f32::from(view.height) * scale).unwrap();
            log.flush().unwrap();
        }
    });
}

fn describe(item: &Item) -> (&'static str, Option<Bounds<Pixels>>, bool, f32) {
    let (scale, view) = VIEW.get();
    match &item.shape {
        Shape::Quad(bounds, radii, fill, edges, _) => {
            let is_solid = matches!(fill, Fill::Solid(color) if color.a >= 1.) && *edges == Edges::default();
            let place = as_painted(*bounds, scale);
            let kind = if *radii != Corners::default() { "round" } else if place.size.width >= view.width && place.size.height >= view.height { "back" } else { "box" };
            let _ = keep_thin(settled(*bounds, scale), scale);
            (kind, Some(place), is_solid, f32::from(radii.top_left) * scale)
        }
        Shape::Image(draw) => {
            let place = as_painted(draw.bounds.intersect(&draw.image), scale);
            let texels = draw.data.size(0).width.0 as f32;
            (if draw.radii == Corners::default() { "photo" } else { "roundphoto" }, Some(place), draw.opacity >= 1. && media::is_opaque(&draw.data), texels)
        }
        Shape::Shadow(bounds, _, shadow) => ("shadow", Some((*bounds + shadow.offset).dilate(shadow.spread_radius + shadow.blur_radius * 2.)), false, 0.),
        Shape::Text(..) => ("text", None, false, 0.),
        Shape::Path(outline, _) => ("path", Some(outline.bounds), false, 0.),
        Shape::Specks(_) => ("specks", None, false, 0.),
        Shape::Masked(..) => ("masked", None, false, 0.),
        _ => ("other", None, false, 0.),
    }
}

pub fn leaves_out(item: &Item, is_hidden: bool) -> bool {
    let is_logged = LOG.with_borrow(|log| matches!(log, Some(Some(_))));
    let kinds = left_out();
    if !is_logged && kinds.is_empty() { return false }
    let (kind, place, is_opaque, extra) = describe(item);
    if is_logged {
        let (scale, _) = VIEW.get();
        let shown = place.map_or(item.clip, |place| place.intersect(&item.clip));
        let at = |v: Pixels| f32::from(v) * scale;
        let whole = place.unwrap_or(item.clip);
        LOG.with_borrow_mut(|log| if let Some(Some(log)) = log {
            writeln!(log, "{kind} {} {} {} {} {} {} {} {} {} {}", at(shown.left()), at(shown.top()), at(shown.right()), at(shown.bottom()), at(whole.size.width), at(whole.size.height), u8::from(is_opaque), extra, u8::from(is_hidden), u8::from(place.is_some())).unwrap();
        });
    }
    kinds.iter().any(|k| k == kind)
}

type Area = [i32; 4];

thread_local! {
    static PARTS: RefCell<HashMap<usize, Vec<Bounds<Pixels>>>> = RefCell::new(HashMap::new());
    static VEILS: RefCell<HashMap<usize, Vec<Bounds<Pixels>>>> = RefCell::new(HashMap::new());
}

fn tries(name: &str) -> bool {
    static TRIES: OnceLock<Vec<String>> = OnceLock::new();
    TRIES.get_or_init(|| std::env::var("LOOM_TRY").map(|t| t.split('+').map(str::to_owned).collect()).unwrap_or_default()).iter().any(|t| t == name)
}

pub fn parts(at: usize) -> Option<Vec<Bounds<Pixels>>> {
    PARTS.with_borrow_mut(|parts| parts.remove(&at))
}

pub fn veils(at: usize) -> Vec<Bounds<Pixels>> {
    VEILS.with_borrow_mut(|veils| veils.remove(&at)).unwrap_or_default()
}

fn cut(area: Area, by: &Area) -> Vec<Area> {
    let [l, t, r, b] = area;
    let [x, y, z, w] = [l.max(by[0]), t.max(by[1]), r.min(by[2]), b.min(by[3])];
    if x >= z || y >= w { return vec![area] }
    [[l, t, r, y], [l, y, x, w], [z, y, r, w], [l, w, r, b]].into_iter().filter(|[l, t, r, b]| r > l && b > t).collect()
}

pub fn look(items: &[Item]) {
    PARTS.with_borrow_mut(HashMap::clear);
    VEILS.with_borrow_mut(HashMap::clear);
    let (under, trim, back) = (tries("under"), tries("trim") || tries("split"), tries("back"));
    let (veil, limit) = (tries("veil"), if tries("split") { 2 } else { 1 });
    if !(under || trim || back || veil) { return }
    let (scale, view) = VIEW.get();
    let whole = |b: Bounds<Pixels>| [b.left(), b.top(), b.right(), b.bottom()].map(|v| (f32::from(v) * scale).round() as i32);
    let mut tops: Vec<Area> = Vec::new();
    let mut places: Vec<usize> = Vec::new();
    let bounds = |[l, t, r, b]: Area| { let at = |v: i32| px(v as f32 / scale); Bounds::from_corners(point(at(l), at(t)), point(at(r), at(b))) };
    for (at, item) in items.iter().enumerate().rev().filter(|(_, item)| !item.is_outside()) {
        let (kind, place, is_opaque, _) = describe(item);
        let Some(place) = place else { continue };
        let area = whole(place.intersect(&item.clip));
        let [l, t, r, b] = area;
        let area = [l.max(0), t.max(0), r.min((f32::from(view.width) * scale) as i32), b.min((f32::from(view.height) * scale) as i32)];
        let mut left = vec![area];
        if veil && kind == "photo" {
            let mut open = vec![area];
            for (top, over) in tops.iter().zip(&places) {
                for part in &open {
                    let hit = [part[0].max(top[0]), part[1].max(top[1]), part[2].min(top[2]), part[3].min(top[3])];
                    if hit[0] < hit[2] && hit[1] < hit[3] {
                        VEILS.with_borrow_mut(|veils| veils.entry(*over).or_default().push(bounds(hit)));
                    }
                }
                open = open.into_iter().flat_map(|part| cut(part, top)).collect();
            }
        }
        match kind {
            "photo" | "box" if under || trim => for top in &tops {
                left = left.into_iter().flat_map(|part| {
                    let rest = cut(part, top);
                    if rest.is_empty() || trim && rest.len() <= limit { rest } else { vec![part] }
                }).collect();
                if left.is_empty() { break }
            },
            "back" if back => for top in &tops {
                left = left.into_iter().flat_map(|part| cut(part, top)).collect();
            },
            _ => {}
        }
        if left != [area] {
            PARTS.with_borrow_mut(|parts| parts.insert(at, left.into_iter().map(bounds).collect()));
        }
        if is_opaque && kind == "photo" { tops.push(area); places.push(at) }
    }
}
