use gpui::Window;
use std::{cell::{Cell, RefCell}, fs::File, io::Write, time::Duration};

struct Shots {
    path: String,
    sums: File,
    ticks: Vec<i32>,
}

thread_local! {
    static SHOTS: RefCell<Option<Option<Shots>>> = const { RefCell::new(None) };
    static TICK: Cell<i32> = const { Cell::new(-31) };
    static KIND: Cell<char> = const { Cell::new('i') };
}

pub fn note(kind: char) {
    KIND.set(kind);
}

fn open() -> Option<Shots> {
    let wanted = std::env::var("LOOM_SHOTS").ok()?;
    let (ticks, path) = wanted.split_once(':')?;
    let ticks = ticks.split(',').filter_map(|tick| tick.parse().ok()).collect();
    Some(Shots { path: path.to_owned(), sums: File::create(format!("{path}.sums")).ok()?, ticks })
}

pub fn tick(window: &mut Window) {
    SHOTS.with_borrow_mut(|shots| {
        let Some(shots) = shots.get_or_insert_with(open) else { return };
        let (tick, kind) = (TICK.get(), KIND.replace('i'));
        TICK.set(tick + 1);
        if (-30..240).contains(&tick) {
            match window.render_to_image() {
                Ok(picture) => {
                    let (width, height) = (picture.size().width.0, picture.size().height.0);
                    let bytes = picture.into_bytes();
                    let sum = bytes.iter().fold(0xcbf2_9ce4_8422_2325u64, |sum, byte| (sum ^ u64::from(*byte)).wrapping_mul(0x100_0000_01b3));
                    writeln!(shots.sums, "{tick} {sum:016x} {kind} {width} {height}").unwrap();
                    if shots.ticks.contains(&tick) {
                        std::fs::write(format!("{}.{tick}", shots.path), bytes).unwrap();
                    }
                }
                Err(error) => writeln!(shots.sums, "{tick} none {kind} {error}").unwrap(),
            }
        }
        if tick < 240 {
            std::thread::sleep(Duration::from_millis(300));
        }
    });
}
