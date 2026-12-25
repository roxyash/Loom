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
use gpui::{App, DrawOutcome, Pixels, Platform, PlatformTextSystem, RenderImage, Size, Window, WindowId};
use safer_ffi::prelude::*;
use std::{
    cell::{Cell, RefCell},
    collections::HashMap,
    env,
    ffi::OsString,
    rc::{Rc, Weak},
    sync::{
        Arc, LazyLock,
        mpsc::{Receiver, RecvTimeoutError, Sender, channel},
    },
    thread,
    time::Duration,
};
use room::Order;
use slot::Bell;
use system::{Mount, Place, Repaint};

const TICK: Duration = Duration::from_micros(16_667);
const LONGEST_RESIZE: Duration = Duration::from_millis(100);
const LONGEST_FRAME: Duration = Duration::from_secs(5);
const LONGEST_END: Duration = Duration::from_secs(2);

struct Settings {
    is_wanted: bool,
    waits: bool,
    tick: Option<Duration>,
}

fn setting(name: &str) -> Option<OsString> {
    if cfg!(feature = "capture") { env::var_os(name) } else { None }
}

fn is_set(name: &str) -> bool {
    setting(name).is_some_and(|value| value != "0")
}

static SETTINGS: LazyLock<Settings> = LazyLock::new(|| {
    let tick = setting("LOOM_APART_TICK").and_then(|tick| tick.to_str()?.parse().ok());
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
    told: Receiver<bool>,
    mount: Option<Box<dyn Mount>>,
    draws_effects: bool,
    extent: Cell<Option<(Size<Pixels>, f32)>>,
    is_ticking: Cell<bool>,
    dropped: RefCell<Vec<Arc<RenderImage>>>,
    studio: Rc<Studio>,
}

fn has_ended_in_time(told: &Receiver<bool>) -> bool {
    std::iter::repeat_with(|| told.recv_timeout(LONGEST_END)).find_map(Result::err) == Some(RecvTimeoutError::Disconnected)
}

struct Studio {
    orders: Option<Sender<Order>>,
    bell: Arc<Bell>,
    told: Receiver<bool>,
    is_stuck: Cell<bool>,
}

impl Studio {
    fn new(fonts: Arc<dyn PlatformTextSystem>) -> Option<Self> {
        let bell = Arc::<Bell>::default();
        let (orders, taken) = channel();
        let (tell, told) = channel();
        let heard = Arc::clone(&bell);
        let paint = move || {
            let _tell: Sender<bool> = tell;
            room::run(&taken, &heard, fonts);
        };
        thread::Builder::new().name("loom-render".into()).spawn(paint).ok()?;
        Some(Self { orders: Some(orders), bell, told, is_stuck: Cell::default() })
    }

    fn shared(fonts: Arc<dyn PlatformTextSystem>) -> Option<Rc<Self>> {
        STUDIO.with_borrow_mut(|shared| {
            shared.upgrade().filter(|studio| !studio.is_stuck.get()).or_else(|| {
                let studio = Rc::new(Self::new(fonts)?);
                *shared = Rc::downgrade(&studio);
                Some(studio)
            })
        })
    }

    fn order(&self, order: Order) -> Option<()> {
        self.orders.as_ref()?.send(order).ok()?;
        self.bell.ring();
        Some(())
    }
}

impl Drop for Studio {
    fn drop(&mut self) {
        self.orders = None;
        self.bell.ring();
        if !self.is_stuck.get() {
            has_ended_in_time(&self.told);
        }
    }
}

impl Link {
    fn start(place: impl FnOnce(Repaint) -> Option<Place>, size: Size<Pixels>, scale: f32, fonts: Arc<dyn PlatformTextSystem>) -> Option<Self> {
        let studio = Studio::shared(fonts)?;
        let slot = Arc::new(Slot::new(Arc::clone(&studio.bell)));
        let again = Arc::clone(&slot);
        let Place { mount, open } = place(Arc::new(move || again.repaint()))?;
        let (tell, told) = channel();
        studio.order(Order { slot: Arc::clone(&slot), open, size, scale, tell })?;
        let mut link = Self { slot, told, mount: Some(mount), draws_effects: false, extent: Cell::default(), is_ticking: Cell::default(), dropped: RefCell::default(), studio };
        link.draws_effects = link.told.recv_timeout(LONGEST_FRAME).ok()?;
        Some(link)
    }

    fn mount<T: Default>(&self, change: impl FnOnce(&(dyn Mount + 'static)) -> T) -> T {
        self.mount.as_deref().map(change).unwrap_or_default()
    }

    fn send(&self, sheet: Sheet) -> bool {
        let (size, scale) = (sheet.size, sheet.scale);
        let is_resized = self.extent.replace(Some((size, scale))) != Some((size, scale));
        if is_resized {
            self.mount(|mount| mount.fit(size, scale));
        }
        #[cfg(feature = "capture")]
        times::sent(self.slot.last() + 1);
        let Some(number) = self.slot.put(sheet) else { return false };
        if SETTINGS.waits || is_resized {
            self.slot.wait(number, if SETTINGS.waits { LONGEST_FRAME } else { LONGEST_RESIZE });
        }
        !self.slot.is_closed()
    }
}

impl Drop for Link {
    fn drop(&mut self) {
        self.slot.close();
        if !has_ended_in_time(&self.told)
            && let Some(mount) = self.mount.take()
        {
            eprintln!("Loom render thread: it still paints a window that is gone");
            self.studio.is_stuck.set(true);
            mount.abandon();
        }
    }
}

thread_local! {
    static STUDIO: RefCell<Weak<Studio>> = const { RefCell::new(Weak::new()) };
    static IS_ASKED: Cell<bool> = const { Cell::new(false) };
    static LINKS: RefCell<HashMap<WindowId, Option<Link>>> = RefCell::default();
}

#[ffi_export]
pub fn loom_host_use_render_thread() -> bool {
    IS_ASKED.set(true);
    system::HAS_STEP
}

fn is_wanted() -> bool {
    system::HAS_STEP && (IS_ASKED.get() || SETTINGS.is_wanted)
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
    let last = with_link(id, |link| {
        link.is_ticking.set(true);
        link.slot.last()
    });
    frame();
    with_link(id, |link| {
        link.is_ticking.set(false);
        if shows_again && last == Some(link.slot.last()) {
            link.slot.repaint();
        }
    });
}

fn awaits_main(id: WindowId) -> bool {
    with_link(id, |link| link.mount(Mount::needs_main) && link.is_ticking.get() && !link.slot.is_closed()).unwrap_or(false)
}

fn present_below(id: WindowId, draw: impl FnOnce() -> DrawOutcome) -> DrawOutcome {
    if with_link(id, |link| link.mount(Mount::needs_main)) != Some(true) {
        return DrawOutcome::Presented;
    }
    let outcome = draw();
    with_link(id, |link| {
        link.is_ticking.set(false);
        link.mount(Mount::main_presented);
    });
    outcome
}

pub fn platform(platform: Rc<dyn Platform>) -> Rc<dyn Platform> {
    #[cfg(feature = "capture")]
    let is_timed = times::are_wanted();
    #[cfg(not(feature = "capture"))]
    let is_timed = false;
    if is_wanted() || is_timed { Rc::new(host::Host(platform)) } else { platform }
}

pub fn begin(size: Size<Pixels>, window: &Window) {
    let id = id(window);
    if !is_wanted() || LINKS.with_borrow(|links| links.contains_key(&id)) {
        return;
    }
    let scale = window.scale_factor();
    let place = |repaint| system::open(window, size.to_device_pixels(scale), repaint);
    let link = text::platform().and_then(|fonts| Link::start(place, size, scale, fonts));
    if link.is_none() {
        eprintln!("Loom render thread: the main thread paints this window");
    }
    keep(id, link);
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
mod tests;
