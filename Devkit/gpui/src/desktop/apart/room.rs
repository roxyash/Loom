use super::{Slot, backstage::Backstage, slot::Work, system::{Easel, Open}};
use crate::desktop::{glass, stage};
use gpui::{
    App, AppContext, Application, Bounds, Context, DrawOutcome, IntoElement, ParentElement, Pixels, PlatformTextSystem, Point, Render,
    RequestFrameOptions, Scene, Size, Styled, Window, WindowBounds, WindowOptions, canvas, div,
};
use std::{
    cell::{Cell, RefCell},
    rc::Rc,
    sync::Arc,
    time::Duration,
};
#[cfg(feature = "capture")]
use std::time::Instant;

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
}

impl Stand {
    fn new(easel: Rc<dyn Easel>, size: Size<Pixels>, scale: f32) -> Rc<Self> {
        Rc::new(Self { easel, size: Cell::new(size), scale: Cell::new(scale), on_frame: RefCell::default(), on_resize: RefCell::default(), is_shown: Cell::default() })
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

struct Closes<'a>(&'a Slot);

impl Drop for Closes<'_> {
    fn drop(&mut self) {
        self.0.close();
    }
}

pub fn run(slot: &Slot, open: Open, size: Size<Pixels>, scale: f32, fonts: Arc<dyn PlatformTextSystem>, opened: impl FnOnce(bool)) -> gpui::Result<()> {
    let _closes = Closes(slot);
    let stand = Stand::new(open(size.to_device_pixels(scale))?, size, scale);
    let (platform, turns) = Backstage::new(Rc::clone(&stand), fonts);
    let app = Application::with_platform(Rc::new(platform)).run_embedded(|_| {});
    let screen = Screen::default();
    let options = WindowOptions { window_bounds: Some(WindowBounds::Windowed(Bounds::new(Point::default(), size))), focus: false, ..WindowOptions::default() };
    let window = app.open_window(options, |_, cx| cx.new(|_| screen.clone()))?;
    app.update(|cx| window.update(cx, |_, window, _| glass::prepare(window)))?;
    turns.run();
    opened(stand.easel.draws_effects());
    let mut is_owed = false;
    while let Some(work) = slot.next(if is_owed { RETRY } else { turns.rest() }) {
        #[cfg(feature = "capture")]
        let began = Instant::now();
        match work {
            Work::Paint(sheet) => {
                stand.fit(sheet.size, sheet.scale);
                drop(screen.0.replace(sheet.scene));
                app.update(|cx| sheet.dropped.into_iter().for_each(|image| cx.drop_image(image, None)));
            }
            Work::Rest if !is_owed => {
                turns.run();
                continue;
            }
            Work::Repaint | Work::Rest => {}
        }
        is_owed = !stand.show();
        slot.painted(!is_owed);
        #[cfg(feature = "capture")]
        super::times::painted(slot, !is_owed, began.elapsed());
        turns.run();
    }
    drop(app);
    turns.clear();
    Ok(())
}
