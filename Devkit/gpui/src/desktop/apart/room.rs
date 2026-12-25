use super::{
    Slot,
    backstage::Backstage,
    slot::{Bell, Work},
    system::{Easel, Open},
};
use crate::desktop::{group, media, stage};
use gpui::{
    AnyWindowHandle, App, AppContext, Application, ApplicationHandle, Bounds, Context, DrawOutcome, IntoElement, ParentElement, Pixels, PlatformTextSystem, Point, Render,
    RequestFrameOptions, Scene, Size, Styled, Window, WindowBounds, WindowOptions, canvas, div,
};
use std::{
    cell::{Cell, RefCell},
    rc::Rc,
    sync::{
        Arc,
        mpsc::{Receiver, Sender, TryRecvError},
    },
    time::{Duration, Instant},
};

const RETRY: Duration = Duration::from_millis(16);

pub type OnFrame = Box<dyn FnMut(RequestFrameOptions)>;
pub type OnResize = Box<dyn FnMut(Size<Pixels>, f32)>;

pub struct Stand {
    pub easel: Rc<dyn Easel>,
    pub size: Cell<Size<Pixels>>,
    pub scale: Cell<f32>,
    pub on_frame: RefCell<Option<OnFrame>>,
    pub on_resize: RefCell<Option<OnResize>>,
    is_shown: Cell<bool>,
    tell: Sender<bool>,
}

impl Stand {
    fn new(easel: Rc<dyn Easel>, size: Size<Pixels>, scale: f32, tell: Sender<bool>) -> Rc<Self> {
        Rc::new(Self { easel, size: Cell::new(size), scale: Cell::new(scale), on_frame: RefCell::default(), on_resize: RefCell::default(), is_shown: Cell::default(), tell })
    }

    fn fit(&self, size: Size<Pixels>, scale: f32) {
        if (self.size.replace(size), self.scale.replace(scale)) == (size, scale) {
            return;
        }
        self.easel.fit(size.to_device_pixels(scale));
        if let Some(mut resize) = self.on_resize.take() {
            resize(size, scale);
            self.on_resize.borrow_mut().get_or_insert(resize);
        }
    }

    pub fn bounds(&self) -> Bounds<Pixels> {
        Bounds::new(Point::default(), self.size.get())
    }

    pub fn draw(&self, scene: &Scene) -> DrawOutcome {
        let outcome = self.easel.draw(scene);
        self.is_shown.set(outcome != DrawOutcome::Deferred);
        outcome
    }

    fn show(&self) -> bool {
        self.is_shown.set(false);
        if let Some(mut frame) = self.on_frame.take() {
            frame(RequestFrameOptions { require_presentation: true, force_render: true, ..RequestFrameOptions::default() });
            self.on_frame.borrow_mut().get_or_insert(frame);
        }
        self.is_shown.get()
    }
}

#[derive(Clone, Default)]
struct Screen(Rc<RefCell<stage::Scene>>);

impl Render for Screen {
    fn render(&mut self, _: &mut Window, _: &mut Context<Self>) -> impl IntoElement {
        let scene = self.0.borrow().clone();
        div().size_full().child(canvas(|_, _, _| (), move |_, (), window: &mut Window, cx: &mut App| scene.paint(window, cx)).size_full())
    }
}

pub struct Order {
    pub slot: Arc<Slot>,
    pub open: Open,
    pub size: Size<Pixels>,
    pub scale: f32,
    pub tell: Sender<bool>,
}

struct Room {
    slot: Arc<Slot>,
    stand: Rc<Stand>,
    screen: Screen,
    window: AnyWindowHandle,
    groups: group::Kept,
    pixels: media::PixelCache,
    retry: Option<Instant>,
}

impl Drop for Room {
    fn drop(&mut self) {
        self.slot.close();
    }
}

impl Room {
    fn open(order: Order, app: &ApplicationHandle, next: &Cell<Option<Rc<Stand>>>) -> gpui::Result<Self> {
        let Order { slot, open, size, scale, tell } = order;
        let stand = Stand::new(open(size.to_device_pixels(scale))?, size, scale, tell);
        let screen = Screen::default();
        let options = WindowOptions { window_bounds: Some(WindowBounds::Windowed(Bounds::new(Point::default(), size))), focus: false, ..WindowOptions::default() };
        next.set(Some(Rc::clone(&stand)));
        let window = app.open_window(options, |_, cx| cx.new(|_| screen.clone()))?.into();
        let _ = stand.tell.send(stand.easel.draws_effects());
        Ok(Self { slot, stand, screen, window, groups: Default::default(), pixels: Default::default(), retry: None })
    }

    fn swap(&mut self) {
        group::swap(&mut self.groups);
        media::swap(&mut self.pixels);
    }

    fn paint(&mut self, app: &ApplicationHandle) -> bool {
        let is_due = self.retry.is_some_and(|due| due <= Instant::now());
        let began = Instant::now();
        match self.slot.next() {
            None => {
                app.update(|cx| drop(self.window.update(cx, |_, window, _| window.remove_window())));
                return false;
            }
            Some(Work::Paint(sheet)) => {
                self.stand.fit(sheet.size, sheet.scale);
                drop(self.screen.0.replace(sheet.scene));
                app.update(|cx| sheet.dropped.into_iter().for_each(|image| cx.drop_image(image, None)));
            }
            Some(Work::Rest) if !is_due => return true,
            Some(Work::Repaint | Work::Rest) => {}
        }
        self.swap();
        let is_shown = self.stand.show();
        self.swap();
        self.retry = (!is_shown).then(|| Instant::now() + RETRY);
        let took = began.elapsed();
        self.slot.painted(is_shown, took);
        #[cfg(feature = "capture")]
        super::times::painted(&self.slot, is_shown, took);
        true
    }
}

pub fn run(orders: &Receiver<Order>, bell: &Bell, fonts: Arc<dyn PlatformTextSystem>) {
    let next = Rc::<Cell<Option<Rc<Stand>>>>::default();
    let (platform, turns) = Backstage::new(Rc::clone(&next), fonts);
    let app = Application::with_platform(Rc::new(platform)).run_embedded(|_| {});
    let mut rooms = Vec::new();
    loop {
        let ended = std::iter::repeat_with(|| orders.try_recv()).find_map(|order| match order.map(|order| Room::open(order, &app, &next)) {
            Ok(Ok(room)) => {
                rooms.push(room);
                None
            }
            Ok(Err(e)) => {
                eprintln!("Loom render thread: {e:#}");
                None
            }
            Err(e) => Some(e),
        });
        rooms.retain_mut(|room| room.paint(&app));
        turns.run();
        if ended == Some(TryRecvError::Disconnected) && rooms.is_empty() {
            break;
        }
        let owed = rooms.iter().filter_map(|room| room.retry).min();
        bell.wait(owed.map_or(turns.rest(), |due| turns.rest().min(due.saturating_duration_since(Instant::now()))));
    }
    drop(app);
    turns.clear();
}
