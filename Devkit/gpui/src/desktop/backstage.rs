use futures::channel::oneshot;
use gpui::*;
use gpui_renderer_wgpu::{GpuContext, WgpuRenderer, WgpuSurfaceConfig};
use loom_x11_surface::Surface;
use raw_window_handle::{DisplayHandle, HandleError, HasDisplayHandle, HasWindowHandle, WindowHandle as Handle};
use std::cell::{Cell, RefCell};
use std::collections::VecDeque;
use std::ffi::OsString;
use std::path::{Path, PathBuf};
use std::rc::Rc;
use std::sync::{Arc, Mutex};
use std::thread::ThreadId;
use std::time::{Duration, Instant};

pub struct Turns {
    owner: ThreadId,
    ready: Mutex<VecDeque<RunnableVariant>>,
    later: Mutex<Vec<(Instant, RunnableVariant)>>,
}

impl Turns {
    fn new() -> Arc<Self> {
        Arc::new(Self { owner: std::thread::current().id(), ready: Mutex::default(), later: Mutex::default() })
    }

    pub fn run(&self) {
        let now = Instant::now();
        let mut later = self.later.lock().unwrap();
        let mut i = 0;
        while i < later.len() {
            if later[i].0 <= now {
                let (_, task) = later.swap_remove(i);
                self.ready.lock().unwrap().push_back(task);
            } else {
                i += 1;
            }
        }
        drop(later);
        loop {
            let Some(task) = self.ready.lock().unwrap().pop_front() else { return };
            task.run();
        }
    }

    pub fn rest(&self) -> Duration {
        let due = self.later.lock().unwrap().iter().map(|(due, _)| *due).min();
        due.map_or(Duration::from_secs(3600), |due| due.saturating_duration_since(Instant::now()))
    }
}

impl PlatformDispatcher for Turns {
    fn is_main_thread(&self) -> bool {
        std::thread::current().id() == self.owner
    }

    fn dispatch(&self, task: RunnableVariant, _: Priority) {
        self.ready.lock().unwrap().push_back(task);
    }

    fn dispatch_on_main_thread(&self, task: RunnableVariant, _: Priority) {
        self.ready.lock().unwrap().push_back(task);
    }

    fn dispatch_after(&self, wait: Duration, task: RunnableVariant) {
        self.later.lock().unwrap().push((Instant::now() + wait, task));
    }

    fn spawn_dedicated_thread(&self, name: String, _: ThreadPriority, body: Box<dyn FnOnce() + Send>) -> gpui::Result<()> {
        std::thread::Builder::new().name(name).spawn(body)?;
        Ok(())
    }
}

type OnFrame = Box<dyn FnMut(RequestFrameOptions)>;
type OnResize = Box<dyn FnMut(Size<Pixels>, f32)>;

pub struct Easel {
    surface: Surface,
    _gpu: GpuContext,
    renderer: RefCell<WgpuRenderer>,
    size: Cell<Size<Pixels>>,
    scale: Cell<f32>,
    on_frame: RefCell<Option<OnFrame>>,
    on_resize: RefCell<Option<OnResize>>,
    pub presented: Cell<u32>,
}

impl Easel {
    pub fn new(surface: Surface, size: Size<Pixels>, scale: f32) -> gpui::Result<Rc<Self>> {
        let gpu: GpuContext = Rc::default();
        let config = WgpuSurfaceConfig { size: size.to_device_pixels(scale), transparent: false, preferred_present_mode: None };
        let renderer = WgpuRenderer::new(gpu.clone(), &surface, config, None)?;
        Ok(Rc::new(Self {
            surface,
            _gpu: gpu,
            renderer: RefCell::new(renderer),
            size: Cell::new(size),
            scale: Cell::new(scale),
            on_frame: RefCell::default(),
            on_resize: RefCell::default(),
            presented: Cell::new(0),
        }))
    }

    pub fn draws_effects(&self) -> bool {
        self.renderer.borrow().supports_backdrop_effects()
    }

    pub fn fit(&self, size: Size<Pixels>, scale: f32) {
        if (size, scale) == (self.size.get(), self.scale.get()) {
            return;
        }
        self.size.set(size);
        self.scale.set(scale);
        self.renderer.borrow_mut().update_drawable_size(size.to_device_pixels(scale));
        let resize = self.on_resize.take();
        if let Some(mut resize) = resize {
            resize(size, scale);
            *self.on_resize.borrow_mut() = Some(resize);
        }
    }

    pub fn frame(&self) {
        let draw = self.on_frame.take();
        if let Some(mut draw) = draw {
            draw(RequestFrameOptions { force_render: true, require_presentation: true, ..Default::default() });
            *self.on_frame.borrow_mut() = Some(draw);
        }
    }
}

struct Canvas {
    blank: Box<dyn PlatformWindow>,
    easel: Rc<Easel>,
}

impl HasWindowHandle for Canvas {
    fn window_handle(&self) -> std::result::Result<Handle<'_>, HandleError> { self.easel.surface.window_handle() }
}

impl HasDisplayHandle for Canvas {
    fn display_handle(&self) -> std::result::Result<DisplayHandle<'_>, HandleError> { self.easel.surface.display_handle() }
}

#[rustfmt::skip]
impl PlatformWindow for Canvas {
    fn draw(&self, scene: &Scene) -> DrawOutcome {
        let mut renderer = self.easel.renderer.borrow_mut();
        if renderer.device_lost() {
            if let Err(e) = renderer.recover(&self.easel.surface) {
                eprintln!("Loom render thread: {e:#}");
            }
            return DrawOutcome::Deferred;
        }
        if !renderer.draw(scene) {
            return DrawOutcome::Deferred;
        }
        self.easel.presented.set(self.easel.presented.get() + 1);
        DrawOutcome::Presented
    }
    fn sprite_atlas(&self) -> Rc<dyn PlatformAtlas> { self.easel.renderer.borrow().sprite_atlas().clone() }
    fn is_subpixel_rendering_supported(&self) -> bool { self.easel.renderer.borrow().supports_dual_source_blending() }
    fn supports_backdrop_effects(&self) -> bool { self.easel.renderer.borrow().supports_backdrop_effects() }
    fn gpu_specs(&self) -> Option<GpuSpecs> { self.easel.renderer.borrow().gpu_specs() }
    fn on_request_frame(&self, callback: OnFrame) { *self.easel.on_frame.borrow_mut() = Some(callback) }
    fn on_resize(&self, callback: OnResize) { *self.easel.on_resize.borrow_mut() = Some(callback) }
    fn bounds(&self) -> Bounds<Pixels> { Bounds::new(Point::default(), self.easel.size.get()) }
    fn window_bounds(&self) -> WindowBounds { WindowBounds::Windowed(self.bounds()) }
    fn content_size(&self) -> Size<Pixels> { self.easel.size.get() }
    fn scale_factor(&self) -> f32 { self.easel.scale.get() }
    fn visibility(&self) -> WindowVisibility { WindowVisibility::Visible }
    fn is_active(&self) -> bool { true }
    fn schedule_frame(&self) {}
    fn is_maximized(&self) -> bool { false }
    fn resize(&mut self, _: Size<Pixels>) {}
    fn appearance(&self) -> WindowAppearance { self.blank.appearance() }
    fn display(&self) -> Option<Rc<dyn PlatformDisplay>> { None }
    fn mouse_position(&self) -> Point<Pixels> { Point::default() }
    fn modifiers(&self) -> Modifiers { Modifiers::default() }
    fn capslock(&self) -> Capslock { Capslock::default() }
    fn set_input_handler(&mut self, handler: PlatformInputHandler) { self.blank.set_input_handler(handler) }
    fn take_input_handler(&mut self) -> Option<PlatformInputHandler> { self.blank.take_input_handler() }
    fn prompt(&self, _: PromptLevel, _: &str, _: Option<&str>, _: &[PromptButton]) -> Option<oneshot::Receiver<usize>> { None }
    fn activate(&self) {}
    fn is_hovered(&self) -> bool { false }
    fn background_appearance(&self) -> WindowBackgroundAppearance { self.blank.background_appearance() }
    fn set_background_appearance(&self, appearance: WindowBackgroundAppearance) { self.blank.set_background_appearance(appearance) }
    fn set_title(&mut self, _: &str) {}
    fn minimize(&self) {}
    fn zoom(&self) {}
    fn toggle_fullscreen(&self) {}
    fn is_fullscreen(&self) -> bool { false }
    fn on_input(&self, _: Box<dyn FnMut(PlatformInput) -> DispatchEventResult>) {}
    fn on_active_status_change(&self, _: Box<dyn FnMut(bool)>) {}
    fn on_visibility_change(&self, _: Box<dyn FnMut(WindowVisibility)>) {}
    fn on_hover_status_change(&self, _: Box<dyn FnMut(bool)>) {}
    fn on_moved(&self, _: Box<dyn FnMut()>) {}
    fn on_display_changed(&self, _: Box<dyn FnMut()>) {}
    fn on_should_close(&self, _: Box<dyn FnMut() -> bool>) {}
    fn on_close(&self, _: Box<dyn FnOnce()>) {}
    fn on_appearance_changed(&self, _: Box<dyn FnMut()>) {}
    fn update_ime_position(&self, _: Bounds<Pixels>) {}
    fn request_decorations(&self, _: WindowDecorations) {}
    fn map_window(&mut self) -> gpui::Result<()> { Ok(()) }
    fn set_exclusive_zone(&self, _: Pixels) {}
    fn set_exclusive_edge(&self, _: gpui::layer_shell::Anchor) {}
    fn set_client_corner_radii(&self, _: Corners<Pixels>) {}
}

struct Keys;

impl PlatformKeyboardLayout for Keys {
    fn id(&self) -> &str { "loom-render" }
    fn name(&self) -> &str { "loom-render" }
}

pub struct Backstage {
    executor: ForegroundExecutor,
    windows: HeadlessWindows,
    fonts: Arc<dyn PlatformTextSystem>,
    easel: Rc<Easel>,
}

impl Backstage {
    pub fn new(easel: Rc<Easel>, fonts: Arc<dyn PlatformTextSystem>) -> (Self, Arc<Turns>) {
        let turns = Turns::new();
        let executor = ForegroundExecutor::new(turns.clone());
        (Self { windows: HeadlessWindows::new(executor.clone()), executor, fonts, easel }, turns)
    }
}

fn nothing<T: 'static>() -> Task<gpui::Result<T>> {
    Task::ready(Err(std::io::Error::from(std::io::ErrorKind::Unsupported).into()))
}

#[rustfmt::skip]
impl Platform for Backstage {
    fn open_window(&self, _: AnyWindowHandle, params: WindowParams) -> gpui::Result<Box<dyn PlatformWindow>> {
        let blank = self.windows.open(params, WindowAppearance::Light);
        Ok(Box::new(Canvas { blank, easel: self.easel.clone() }))
    }
    fn platform_info(&self) -> PlatformInfo { PlatformInfo { os: OperatingSystem::Linux, target: PlatformTarget::Native } }
    fn foreground_executor(&self) -> ForegroundExecutor { self.executor.clone() }
    fn text_system(&self) -> Arc<dyn PlatformTextSystem> { self.fonts.clone() }
    fn run(&self, launched: Box<dyn 'static + FnOnce()>) { launched() }
    fn quit(&self) {}
    fn restart(&self, _: Option<PathBuf>, _: Vec<OsString>) {}
    fn activate(&self, _: bool) {}
    fn displays(&self) -> Vec<Rc<dyn PlatformDisplay>> { vec![] }
    fn primary_display(&self) -> Option<Rc<dyn PlatformDisplay>> { None }
    fn on_displays_changed(&self, _: Box<dyn FnMut()>) {}
    fn active_window(&self) -> Option<AnyWindowHandle> { None }
    fn window_appearance(&self) -> WindowAppearance { WindowAppearance::Light }
    fn open_url(&self, _: &str) {}
    fn on_open_urls(&self, _: Box<dyn FnMut(Vec<String>)>) {}
    fn register_url_scheme(&self, _: &str) -> Task<gpui::Result<()>> { nothing() }
    fn prompt_for_paths(&self, _: PathPromptOptions) -> oneshot::Receiver<gpui::Result<Option<Vec<PathBuf>>>> { oneshot::channel().1 }
    fn prompt_for_new_path(&self, _: &Path, _: Option<&str>) -> oneshot::Receiver<gpui::Result<Option<PathBuf>>> { oneshot::channel().1 }
    fn reveal_path(&self, _: &Path) {}
    fn open_with_system(&self, _: &Path) {}
    fn on_quit(&self, _: Box<dyn FnMut() -> bool>) {}
    fn on_reopen(&self, _: Box<dyn FnMut()>) {}
    fn prevent_app_nap(&self, _: &str) -> ActivityGuard { ActivityGuard::new(|| {}) }
    fn prevent_idle_sleep(&self, _: &str) -> Task<gpui::Result<ActivityGuard>> { nothing() }
    fn app_path(&self) -> gpui::Result<PathBuf> { Ok(std::env::current_exe()?) }
    fn path_for_auxiliary_executable(&self, _: &str) -> gpui::Result<PathBuf> { Ok(std::env::current_exe()?) }
    fn set_cursor_style(&self, _: CursorStyle) {}
    fn hide_cursor_until_mouse_moves(&self) {}
    fn is_cursor_visible(&self) -> bool { true }
    fn should_auto_hide_scrollbars(&self) -> bool { false }
    fn read_clipboard(&self, _: ClipboardKind) -> Option<ClipboardItem> { None }
    fn write_clipboard(&self, _: ClipboardKind, _: ClipboardItem) {}
    fn write_credentials(&self, _: &str, _: &str, _: &[u8]) -> Task<gpui::Result<()>> { nothing() }
    fn read_credentials(&self, _: &str) -> Task<gpui::Result<Option<(String, Vec<u8>)>>> { nothing() }
    fn delete_credentials(&self, _: &str) -> Task<gpui::Result<()>> { nothing() }
    fn keyboard_layout(&self) -> Box<dyn PlatformKeyboardLayout> { Box::new(Keys) }
    fn on_keyboard_layout_change(&self, _: Box<dyn FnMut()>) {}
}
