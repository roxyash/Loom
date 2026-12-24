use super::{flight, stage};
use gpui::{BgraImage, Bounds, MonochromeSprite, Pixels, PlatformWindow, PolychromeSprite, Quad, Scene, Shadow, SubpixelSprite, Window, px, quad, rgba};
use std::cell::{Cell, RefCell};
use std::collections::HashMap;
use std::io::Write;

struct Kept {
    scene: Scene,
    tags: [Vec<u64>; 5],
    keys: Vec<u64>,
}

thread_local! {
    static KEPT: RefCell<Option<Kept>> = const { RefCell::new(None) };
    static KEYS: RefCell<Vec<u64>> = const { RefCell::new(Vec::new()) };
    static CHECKS: Cell<bool> = const { Cell::new(false) };
    static REPORT: RefCell<Option<[std::fs::File; 2]>> = const { RefCell::new(None) };
    static TICK: Cell<i32> = const { Cell::new(-31) };
}

fn report(which: usize, bytes: &[u8]) {
    REPORT.with_borrow_mut(|files| {
        let files = files.get_or_insert_with(|| {
            let path = std::env::var("LOOM_FLIGHT_LOG").unwrap_or_else(|_| "/tmp/flight".into());
            ["pictures", "numbers"].map(|end| std::fs::File::create(format!("{path}.{end}")).unwrap())
        });
        files[which].write_all(bytes).unwrap();
    });
}

pub fn ticked(later: bool) {
    TICK.set(TICK.get() + 1);
    CHECKS.set(later);
}

pub fn numbers(scene: &stage::Scene) {
    let rows = scene.numbers();
    let mut bytes = vec![];
    for head in [TICK.get(), i32::from(CHECKS.get()), rows.len() as i32] {
        bytes.extend(head.to_le_bytes());
    }
    for (key, row) in rows {
        bytes.extend(key.to_le_bytes());
        row.iter().for_each(|v| bytes.extend(v.to_le_bytes()));
    }
    report(1, &bytes);
}

pub fn painted(keys: Vec<u64>) {
    KEYS.set(keys);
}

pub fn mark(window: &mut Window, item: usize, clip: Bounds<Pixels>) {
    let device = window.scale_factor();
    let mut edges = gpui::Edges::default();
    edges.top = px(2. * gpui::MARK);
    edges.left = px(item as f32 / device);
    window.paint_quad(quad(clip, gpui::Corners::all(px(1.)), rgba(0), edges, rgba(0x000000ff), gpui::BorderStyle::Solid));
}

fn pairs(old: &[u64], new: &[u64]) -> Vec<Option<usize>> {
    let head = old.iter().zip(new).take_while(|(a, b)| a == b).count();
    let tail = old[head..].iter().rev().zip(new[head..].iter().rev()).take_while(|(a, b)| a == b).count();
    let mut found: Vec<Option<usize>> = (0..old.len()).map(|i| (i < head).then_some(i)).collect();
    for i in 0..tail {
        found[old.len() - 1 - i] = Some(new.len() - 1 - i);
    }
    let (a, b) = (&old[head..old.len() - tail], &new[head..new.len() - tail]);
    let wide = b.len() + 1;
    let mut best = vec![0u32; (a.len() + 1) * wide];
    for i in (0..a.len()).rev() {
        for j in (0..b.len()).rev() {
            best[i * wide + j] = if a[i] == b[j] { best[(i + 1) * wide + j + 1] + 1 } else { best[(i + 1) * wide + j].max(best[i * wide + j + 1]) };
        }
    }
    let (mut i, mut j) = (0, 0);
    while i < a.len() && j < b.len() {
        if a[i] == b[j] {
            found[head + i] = Some(head + j);
            i += 1;
            j += 1;
        } else if best[(i + 1) * wide + j] >= best[i * wide + j + 1] {
            i += 1;
        } else {
            j += 1;
        }
    }
    found
}

#[derive(Clone, Copy, PartialEq)]
enum Way {
    Order,
    Tiles,
    Paint,
}

#[derive(Default)]
struct Tally {
    gone: usize,
    fresh: usize,
}

fn moved(kept: &Kept, now: &Scene, keys: &[u64], way: Way) -> (Scene, Tally) {
    let mut made = Scene::default();
    flight::copy(&kept.scene, &mut made);
    let mut tally = Tally::default();
    let to_new = pairs(&kept.keys, keys);
    let mut to_old = vec![None; keys.len()];
    for (old, new) in to_new.iter().enumerate() {
        if let Some(new) = new {
            to_old[*new] = Some(old);
        }
    }
    let mut highest: HashMap<u64, u32> = HashMap::new();
    macro_rules! note {
        ($list:ident, $lane:expr) => {
            for (shape, tag) in kept.scene.$list.iter().zip(&kept.tags[$lane]) {
                let most = highest.entry(tag >> 16).or_insert(0);
                *most = (*most).max(shape.order);
            }
        };
    }
    note!(shadows, 0);
    note!(quads, 1);
    note!(monochrome_sprites, 2);
    note!(subpixel_sprites, 3);
    note!(polychrome_sprites, 4);
    let mut before = vec![0; keys.len()];
    let mut last = 0;
    for (new, order) in before.iter_mut().enumerate() {
        if let Some(own) = to_old[new].and_then(|old| highest.get(&(old as u64))) {
            last = *own;
        }
        *order = last;
    }
    let outside = u64::from(u32::MAX);
    let place = |item: u64| if item == outside { 0 } else { item as u32 + 1 };
    macro_rules! carry {
        ($list:ident, $lane:expr, $shape:ident, $key:expr, $keep:expr) => {{
            let spots: HashMap<u64, usize> = now.tags[$lane].iter().enumerate().map(|(i, tag)| (*tag, i)).collect();
            let mut used = vec![false; now.$list.len()];
            let mut list = vec![];
            let keep = $keep;
            for (old, tag) in kept.scene.$list.iter().zip(&kept.tags[$lane]) {
                let item = if tag >> 16 == outside { Some(outside) } else { to_new[(tag >> 16) as usize].map(|new| new as u64) };
                let Some(&i) = item.and_then(|item| spots.get(&(item << 16 | tag & 0xffff))) else {
                    tally.gone += 1;
                    continue;
                };
                used[i] = true;
                let order = if way == Way::Paint { place(item.unwrap()) } else { old.order };
                let mut shape = $shape { order, ..now.$list[i] };
                keep(&mut shape, old);
                list.push(shape);
            }
            for (i, new) in now.$list.iter().enumerate().filter(|(i, _)| !used[*i]) {
                tally.fresh += 1;
                let item = now.tags[$lane][i] >> 16;
                let order = if way == Way::Paint { place(item) } else if item == outside { 0 } else { before[item as usize] };
                list.push($shape { order, ..*new });
            }
            list.sort_by_key($key);
            made.$list = list;
        }};
    }
    carry!(shadows, 0, Shadow, |s| (s.order, 0), |_: &mut Shadow, _: &Shadow| {});
    carry!(quads, 1, Quad, |s| (s.order, 0), |_: &mut Quad, _: &Quad| {});
    carry!(monochrome_sprites, 2, MonochromeSprite, |s| (s.order, s.tile.texture_id.index), |s: &mut MonochromeSprite, old: &MonochromeSprite| if way == Way::Tiles {
        s.tile = old.tile;
        s.bounds.size = old.bounds.size;
    });
    carry!(subpixel_sprites, 3, SubpixelSprite, |s| (s.order, s.tile.texture_id.index), |s: &mut SubpixelSprite, old: &SubpixelSprite| if way == Way::Tiles {
        s.tile = old.tile;
        s.bounds.size = old.bounds.size;
    });
    carry!(polychrome_sprites, 4, PolychromeSprite, |s| (s.order, s.tile.texture_id.index), |_: &mut PolychromeSprite, _: &PolychromeSprite| {});
    (made, tally)
}

fn faults(a: &BgraImage, b: &BgraImage) -> (usize, u8) {
    let unlike = a.pixels().iter().zip(b.pixels()).filter(|(a, b)| a != b);
    unlike.fold((0, 0), |(count, most), (a, b)| (count + 1, a.iter().zip(b).fold(most, |most, (a, b)| most.max(a.abs_diff(*b)))))
}

pub fn shown(scene: &Scene, pane: &dyn PlatformWindow) {
    let keys = KEYS.with_borrow(Clone::clone);
    if !CHECKS.get() {
        let mut own = Scene::default();
        flight::copy(scene, &mut own);
        KEPT.set(Some(Kept { scene: own, tags: scene.tags.clone(), keys }));
        return report(0, format!("{} new {}\n", TICK.get(), scene.len()).as_bytes());
    }
    KEPT.with_borrow(|kept| {
        let Some(kept) = kept else { return };
        let Ok(real) = pane.render_to_image(scene) else { return report(0, b"no picture\n") };
        let mut line = format!("{} later {} {}", TICK.get(), scene.len(), scene.batches().count());
        for way in [Way::Order, Way::Tiles, Way::Paint] {
            let (made, tally) = moved(kept, scene, &keys, way);
            let Ok(picture) = pane.render_to_image(&made) else { return report(0, b"no picture\n") };
            let (count, most) = faults(&real, &picture);
            line += &format!(" | {count} {most} {} {} {}", made.batches().count(), tally.gone, tally.fresh);
        }
        report(0, (line + "\n").as_bytes());
    });
}
