use std::{
    sync::{Arc, Condvar, Mutex, MutexGuard, PoisonError},
    time::Duration,
};

#[derive(Debug, PartialEq)]
pub enum Work<T> {
    Paint(T),
    Repaint,
    Rest,
}

#[derive(Default)]
pub struct Bell {
    is_rung: Mutex<bool>,
    changed: Condvar,
}

impl Bell {
    pub fn ring(&self) {
        *self.is_rung.lock().unwrap_or_else(PoisonError::into_inner) = true;
        self.changed.notify_all();
    }

    pub fn wait(&self, longest: Duration) {
        let is_rung = self.is_rung.lock().unwrap_or_else(PoisonError::into_inner);
        let (mut is_rung, _) = self.changed.wait_timeout_while(is_rung, longest, |is_rung| !*is_rung).unwrap_or_else(PoisonError::into_inner);
        *is_rung = false;
    }
}

struct Inside<T> {
    waiting: Option<T>,
    put: u64,
    taken: u64,
    shown: u64,
    took: Duration,
    is_painting: bool,
    repaints: bool,
    is_closed: bool,
}

pub struct Slot<T> {
    inside: Mutex<Inside<T>>,
    changed: Condvar,
    bell: Arc<Bell>,
}

impl<T> Slot<T> {
    pub fn new(bell: Arc<Bell>) -> Self {
        let inside = Inside { waiting: None, put: 0, taken: 0, shown: 0, took: Duration::ZERO, is_painting: false, repaints: false, is_closed: false };
        Self { inside: Mutex::new(inside), changed: Condvar::new(), bell }
    }

    fn lock(&self) -> MutexGuard<'_, Inside<T>> {
        self.inside.lock().unwrap_or_else(PoisonError::into_inner)
    }

    fn change<R>(&self, change: impl FnOnce(&mut Inside<T>) -> R) -> R {
        let changed = change(&mut self.lock());
        self.changed.notify_all();
        changed
    }

    fn tell<R>(&self, change: impl FnOnce(&mut Inside<T>) -> R) -> R {
        let changed = self.change(change);
        self.bell.ring();
        changed
    }

    pub fn put(&self, value: T) -> Option<u64> {
        let (number, _replaced) = self.tell(|inside| {
            if inside.is_closed {
                return (None, Some(value));
            }
            inside.put += 1;
            (Some(inside.put), inside.waiting.replace(value))
        });
        number
    }

    pub fn repaint(&self) {
        self.tell(|inside| inside.repaints = inside.put > 0);
    }

    pub fn last(&self) -> u64 {
        self.lock().put
    }

    #[cfg(feature = "capture")]
    pub fn shown(&self) -> u64 {
        self.lock().shown
    }

    pub fn is_busy(&self, tick: Duration) -> bool {
        let inside = self.lock();
        !inside.is_closed && (inside.waiting.is_some() || inside.is_painting && inside.took > tick)
    }

    pub fn wait(&self, number: u64, longest: Duration) -> bool {
        let inside = self.lock();
        let is_awaited = |inside: &mut Inside<T>| !inside.is_closed && inside.shown < number;
        let (inside, _) = self.changed.wait_timeout_while(inside, longest, is_awaited).unwrap_or_else(PoisonError::into_inner);
        inside.shown >= number
    }

    pub fn is_closed(&self) -> bool {
        self.lock().is_closed
    }

    pub fn close(&self) {
        let _waiting = self.tell(|inside| {
            inside.is_closed = true;
            inside.waiting.take()
        });
    }

    pub fn next(&self) -> Option<Work<T>> {
        let mut inside = self.lock();
        if inside.is_closed {
            return None;
        }
        let work = match (inside.waiting.take(), std::mem::take(&mut inside.repaints)) {
            (Some(value), _) => Work::Paint(value),
            (None, true) => Work::Repaint,
            (None, false) => return Some(Work::Rest),
        };
        inside.taken = inside.put;
        inside.is_painting = true;
        Some(work)
    }

    pub fn painted(&self, is_shown: bool, took: Duration) {
        self.change(|inside| {
            inside.is_painting = false;
            inside.took = took;
            if is_shown {
                inside.shown = inside.taken;
            }
        });
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::{thread, time::Instant};

    const NOW: Duration = Duration::ZERO;
    const TICK: Duration = Duration::from_millis(16);
    const LONG: Duration = Duration::from_secs(30);

    #[test]
    fn a_newer_value_takes_the_place_of_one_that_waits() {
        let slot = Slot::new(Arc::default());
        let values: Vec<_> = (0..4).map(Arc::new).collect();
        for (at, value) in values.iter().enumerate() {
            assert_eq!(slot.put(Arc::clone(value)), Some(at as u64 + 1));
        }
        assert_eq!(values.iter().map(Arc::strong_count).collect::<Vec<_>>(), [1, 1, 1, 2]);
        assert_eq!(slot.next(), Some(Work::Paint(Arc::clone(&values[3]))));
        assert_eq!(slot.next(), Some(Work::Rest));
    }

    #[test]
    fn a_replaced_value_counts_as_shown_with_the_one_that_replaced_it() {
        let slot = Slot::new(Arc::default());
        let (first, second) = (slot.put('a').unwrap(), slot.put('b').unwrap());
        assert!(!slot.wait(first, NOW));
        slot.next();
        let third = slot.put('c').unwrap();
        slot.painted(true, NOW);
        assert_eq!([first, second, third].map(|number| slot.wait(number, NOW)), [true, true, false]);
    }

    #[test]
    fn a_value_that_could_not_be_shown_is_still_awaited() {
        let slot = Slot::new(Arc::default());
        let number = slot.put('a').unwrap();
        slot.next();
        slot.painted(false, NOW);
        assert!(!slot.wait(number, NOW));
        assert_eq!(slot.next(), Some(Work::Rest));
        slot.painted(true, NOW);
        assert!(slot.wait(number, NOW));
    }

    #[test]
    fn it_is_busy_while_a_value_waits_or_one_is_painted_for_longer_than_a_tick() {
        let slot = Slot::new(Arc::default());
        assert!(!slot.is_busy(TICK));
        slot.put('a');
        assert!(slot.is_busy(TICK));
        slot.next();
        assert!(!slot.is_busy(TICK));
        slot.painted(true, TICK * 2);
        assert!(!slot.is_busy(TICK));
        slot.put('b');
        slot.next();
        assert!(slot.is_busy(TICK));
        slot.painted(true, TICK / 2);
        slot.put('c');
        slot.next();
        assert!(!slot.is_busy(TICK));
        slot.put('d');
        assert!(slot.is_busy(TICK));
        slot.close();
        assert!(!slot.is_busy(TICK));
    }

    #[test]
    fn only_something_that_was_put_is_painted_again() {
        let slot = Slot::new(Arc::default());
        slot.repaint();
        assert_eq!(slot.next(), Some(Work::Rest));
        slot.put('a');
        slot.repaint();
        assert_eq!(slot.next(), Some(Work::Paint('a')));
        assert_eq!(slot.next(), Some(Work::Rest));
        slot.repaint();
        assert_eq!(slot.next(), Some(Work::Repaint));
        assert_eq!(slot.next(), Some(Work::Rest));
    }

    #[test]
    fn closing_lets_go_of_what_waits_and_wakes_both_sides() {
        let slot = Arc::new(Slot::new(Arc::default()));
        let value = Arc::new(());
        slot.put(Arc::clone(&value));
        let main = thread::spawn({
            let slot = Arc::clone(&slot);
            move || slot.wait(1, LONG)
        });
        slot.close();
        assert!(!main.join().unwrap());
        assert_eq!(Arc::strong_count(&value), 1);
        assert_eq!(slot.next(), None);
        assert_eq!(slot.put(Arc::clone(&value)), None);
        assert_eq!(Arc::strong_count(&value), 1);
        assert!(slot.is_closed());
    }

    #[test]
    fn a_bell_that_rang_before_the_wait_is_heard_once() {
        let bell = Bell::default();
        let began = Instant::now();
        bell.ring();
        bell.ring();
        bell.wait(LONG);
        assert!(began.elapsed() < LONG);
        let began = Instant::now();
        bell.wait(TICK);
        assert!(began.elapsed() >= TICK);
    }

    #[test]
    fn slots_with_one_bell_wake_the_same_painter() {
        let bell = Arc::<Bell>::default();
        let slots = [Slot::new(Arc::clone(&bell)), Slot::new(Arc::clone(&bell))];
        for slot in &slots {
            slot.put('a');
            let began = Instant::now();
            bell.wait(LONG);
            assert!(began.elapsed() < LONG);
            assert_eq!(slot.next(), Some(Work::Paint('a')));
        }
    }
}
