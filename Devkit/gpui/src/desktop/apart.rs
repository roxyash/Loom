mod backstage;
mod host;
mod room;
mod slot;
mod system;
#[cfg(feature = "capture")]
mod times;

#[cfg(feature = "capture")]
pub use times::ticked;

use super::{stage, text};
use gpui::{App, Pixels, Platform, PlatformTextSystem, RenderImage, Size, Window, WindowId};
use std::{
    cell::{Cell, RefCell},
    collections::HashMap,
    env,
    rc::Rc,
    sync::{Arc, LazyLock, mpsc},
    thread::{self, JoinHandle},
    time::Duration,
};
use system::Open;

const TICK: Duration = Duration::from_micros(16_667);
const LONGEST_RESIZE: Duration = Duration::from_millis(100);
const LONGEST_FRAME: Duration = Duration::from_secs(5);

struct Settings {
    is_wanted: bool,
    waits: bool,
    tick: Option<Duration>,
}

fn is_set(name: &str) -> bool {
    env::var_os(name).is_some_and(|value| value != "0")
}

static SETTINGS: LazyLock<Settings> = LazyLock::new(|| {
    let tick = env::var("LOOM_APART_TICK").ok().and_then(|tick| tick.parse().ok());
    Settings { is_wanted: is_set("LOOM_APART"), waits: is_set("LOOM_APART_WAIT"), tick: tick.map(Duration::from_millis) }
});

pub struct Sheet {
    scene: stage::Scene,
    size: Size<Pixels>,
    scale: f32,
    dropped: Vec<Arc<RenderImage>>,
}

pub type Slot = slot::Slot<Sheet>;

struct Link {
    slot: Arc<Slot>,
    thread: Option<JoinHandle<()>>,
    draws_effects: bool,
    extent: Cell<Option<(Size<Pixels>, f32)>>,
    dropped: RefCell<Vec<Arc<RenderImage>>>,
}

impl Link {
    fn start(open: Open, size: Size<Pixels>, scale: f32, fonts: Arc<dyn PlatformTextSystem>) -> Option<Self> {
        let slot = Arc::<Slot>::default();
        let (tell, told) = mpsc::channel();
        let thread = thread::Builder::new().name("loom-render".into()).spawn({
            let slot = Arc::clone(&slot);
            move || {
                let opened = |draws_effects| {
                    let _ = tell.send(draws_effects);
                };
                if let Err(e) = room::run(&slot, open, size, scale, fonts, opened) {
                    eprintln!("Loom render thread: {e:#}");
                }
            }
        });
        let mut link = Self { slot, thread: Some(thread.ok()?), draws_effects: false, extent: Cell::default(), dropped: RefCell::default() };
        link.draws_effects = told.recv().ok()?;
        Some(link)
    }

    fn send(&self, sheet: Sheet) -> bool {
        let extent = Some((sheet.size, sheet.scale));
        #[cfg(feature = "capture")]
        times::sent(self.slot.last() + 1);
        let Some(number) = self.slot.put(sheet) else { return false };
        let is_resized = self.extent.replace(extent) != extent;
        if SETTINGS.waits || is_resized {
            self.slot.wait(number, if SETTINGS.waits { LONGEST_FRAME } else { LONGEST_RESIZE });
        }
        !self.slot.is_closed()
    }
}

impl Drop for Link {
    fn drop(&mut self) {
        self.slot.close();
        if let Some(thread) = self.thread.take() {
            let _ = thread.join();
        }
    }
}

thread_local! {
    static LINKS: RefCell<HashMap<WindowId, Option<Link>>> = RefCell::default();
}

fn id(window: &Window) -> WindowId {
    window.window_handle().window_id()
}

fn with_link<T>(id: WindowId, read: impl FnOnce(&Link) -> T) -> Option<T> {
    LINKS.with_borrow(|links| links.get(&id)?.as_ref().map(read))
}

fn keep(id: WindowId, link: Option<Link>) {
    let _old = LINKS.with_borrow_mut(|links| links.insert(id, link));
}

fn close(id: WindowId) {
    let _old = LINKS.with_borrow_mut(|links| links.remove(&id));
}

fn is_running(id: WindowId) -> bool {
    with_link(id, |link| !link.slot.is_closed()).unwrap_or(false)
}

fn has_ended(id: WindowId) -> bool {
    with_link(id, |link| link.slot.is_closed()).unwrap_or(false)
}

fn requested(id: WindowId, shows_again: bool, frame: impl FnOnce()) {
    let last = with_link(id, |link| link.slot.last());
    frame();
    if shows_again {
        with_link(id, |link| {
            if last == Some(link.slot.last()) {
                link.slot.repaint();
            }
        });
    }
}

pub fn platform(platform: Rc<dyn Platform>) -> Rc<dyn Platform> {
    #[cfg(feature = "capture")]
    let is_timed = times::are_wanted();
    #[cfg(not(feature = "capture"))]
    let is_timed = false;
    if SETTINGS.is_wanted || is_timed { Rc::new(host::Host(platform)) } else { platform }
}

pub fn begin(size: Size<Pixels>, window: &Window) {
    let id = id(window);
    if !SETTINGS.is_wanted || LINKS.with_borrow(|links| links.contains_key(&id)) {
        return;
    }
    let link = text::platform().zip(system::open(window)).and_then(|(fonts, open)| Link::start(open, size, window.scale_factor(), fonts));
    if link.is_none() {
        eprintln!("Loom render thread: the main thread paints this window");
    }
    keep(id, link);
}

pub fn is_active(window: &Window) -> bool {
    is_running(id(window))
}

pub fn draws_effects(window: &Window) -> bool {
    with_link(id(window), |link| link.draws_effects).unwrap_or_else(|| window.supports_backdrop_effects())
}

pub fn is_busy(window: &Window, cx: &App) -> bool {
    let tick = || SETTINGS.tick.or_else(|| window.refresh_interval(cx)).unwrap_or(TICK);
    with_link(id(window), |link| link.slot.is_busy(tick())).unwrap_or(false)
}

pub fn send(scene: &stage::Scene, size: Size<Pixels>, window: &Window) -> bool {
    let id = id(window);
    let is_sent = with_link(id, |link| link.send(Sheet { scene: scene.clone(), size, scale: window.scale_factor(), dropped: link.dropped.take() }));
    if is_sent == Some(false) {
        keep(id, None);
    }
    is_sent == Some(true)
}

pub fn drop_image(image: Arc<RenderImage>, window: &mut Window, cx: &mut App) {
    LINKS.with_borrow(|links| links.values().flatten().for_each(|link| link.dropped.borrow_mut().push(Arc::clone(&image))));
    cx.drop_image(image, Some(window));
}

pub fn paint(scene: &stage::Scene, size: Size<Pixels>, window: &mut Window, cx: &mut App) {
    if send(scene, size, window) {
        scene.point(window);
    } else {
        scene.paint(window, cx);
    }
}

#[cfg(test)]
pub mod tests;
