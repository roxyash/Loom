use super::{Slot, is_set};
use std::{
    cell::Cell,
    sync::{LazyLock, Mutex, PoisonError},
    time::{Duration, Instant},
};

static SAYS_SHOWN: LazyLock<bool> = LazyLock::new(|| is_set("LOOM_APART_TIMES"));
static SAYS_PAINTED: LazyLock<bool> = LazyLock::new(|| is_set("LOOM_APART_STATS"));
static SENT: Mutex<Vec<(u64, Began)>> = Mutex::new(Vec::new());

thread_local! {
    static BEGAN: Cell<Option<Began>> = const { Cell::new(None) };
    static JOBS: Cell<(u32, u32)> = const { Cell::new((0, 0)) };
}

#[derive(Clone, Copy)]
struct Began {
    step: u32,
    at: Instant,
}

impl Began {
    fn say(self) {
        eprintln!("shown {} {}", self.step, self.at.elapsed().as_micros());
    }
}

pub fn are_wanted() -> bool {
    *SAYS_SHOWN
}

pub fn ticked(time: f64, at: Instant) {
    if are_wanted() {
        BEGAN.set(Some(Began { step: (time * 120.).round() as u32, at }));
    }
}

pub fn drawn() {
    if let Some(began) = BEGAN.take() {
        began.say();
    }
}

pub fn sent(number: u64) {
    if let Some(began) = BEGAN.take() {
        SENT.lock().unwrap_or_else(PoisonError::into_inner).push((number, began));
    }
}

pub fn painted(slot: &Slot, is_shown: bool, took: Duration) {
    let (jobs, shown) = JOBS.get();
    let (jobs, shown) = (jobs + 1, shown + u32::from(is_shown));
    JOBS.set((jobs, shown));
    if *SAYS_PAINTED {
        eprintln!("apart-job {jobs} presented {shown} us {}", took.as_micros());
    }
    if are_wanted() && is_shown {
        let last = slot.shown();
        let shown: Vec<_> = SENT.lock().unwrap_or_else(PoisonError::into_inner).extract_if(.., |(number, _)| *number <= last).collect();
        shown.into_iter().for_each(|(_, began)| began.say());
    }
}
