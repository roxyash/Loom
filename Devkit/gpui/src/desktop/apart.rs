use super::{flight, stage, text, window};
use gpui::*;
use gpui_renderer_wgpu::{GpuContext, WgpuRenderer, WgpuSurfaceConfig};
use loom_x11_surface::Surface;
use raw_window_handle::{HasWindowHandle, RawWindowHandle};
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::Rc;
use std::sync::{Arc, mpsc};
use std::thread::JoinHandle;

struct Job {
    scene: stage::Carried,
    size: Size<Pixels>,
    scale: f32,
    blocks: Vec<(u32, Arc<text::Block>)>,
    dropped: Vec<Arc<RenderImage>>,
}

struct Link {
    jobs: Option<mpsc::SyncSender<Job>>,
    drawn: mpsc::Receiver<()>,
    waits: bool,
    thread: Option<JoinHandle<()>>,
    sent: HashMap<u32, Arc<text::Block>>,
}

impl Drop for Link {
    fn drop(&mut self) {
        self.jobs.take();
        if let Some(thread) = self.thread.take() {
            let _ = thread.join();
        }
    }
}

thread_local! {
    static LINK: RefCell<Option<Link>> = const { RefCell::new(None) };
    static DROPPED: RefCell<Vec<Arc<RenderImage>>> = const { RefCell::new(Vec::new()) };
    static CURRENT: RefCell<stage::Scene> = RefCell::default();
    static PRESENTED: std::cell::Cell<u32> = const { std::cell::Cell::new(0) };
}

pub fn on() -> bool {
    flight::mode() == 7
}

pub fn running() -> bool {
    LINK.with_borrow(Option::is_some)
}

pub fn dropped(image: &Arc<RenderImage>) {
    if on() && running() {
        DROPPED.with_borrow_mut(|all| all.push(image.clone()));
    }
}

pub fn stop() {
    let link = LINK.take();
    drop(link);
}

pub fn send(window: &Window, scene: &stage::Scene, size: Size<Pixels>) {
    LINK.with_borrow_mut(|link| {
        let link = link.get_or_insert_with(|| start(window, size));
        let mut blocks = Vec::new();
        scene.texts(&mut |id| {
            if let Some(block) = text::block(id)
                && !link.sent.get(&id).is_some_and(|sent| Arc::ptr_eq(sent, &block))
            {
                link.sent.insert(id, block.clone());
                blocks.push((id, block));
            }
        });
        if std::env::var_os("LOOM_APART_NOCOPY").is_some() {
            return;
        }
        let (scene, lost) = scene.carried();
        if lost > 0 && std::env::var_os("LOOM_APART_LOST").is_some() {
            eprintln!("apart: {lost} effect items left out");
        }
        let job = Job { scene, size, scale: window.scale_factor(), blocks, dropped: DROPPED.take() };
        if let Some(jobs) = &link.jobs {
            jobs.send(job).expect("the render thread is gone");
        }
        if link.waits {
            let _ = link.drawn.recv();
        } else {
            while link.drawn.try_recv().is_ok() {}
        }
    })
}

fn start(window: &Window, size: Size<Pixels>) -> Link {
    let handle = HasWindowHandle::window_handle(window).expect("no window handle").as_raw();
    let RawWindowHandle::Xcb(handle) = handle else { panic!("not an X11 window") };
    let surface = Surface::open(handle.window, handle.visual_id).expect("no X connection");
    let fonts = text::platform().expect("no text system");
    let (jobs, queue) = mpsc::sync_channel(1);
    let (done, drawn) = mpsc::channel();
    let scale = window.scale_factor();
    let thread = std::thread::Builder::new()
        .name("loom-render".into())
        .spawn(move || run(surface, fonts, size, scale, queue, done))
        .expect("no thread");
    Link { jobs: Some(jobs), drawn, waits: std::env::var_os("LOOM_APART_WAIT").is_some(), thread: Some(thread), sent: HashMap::new() }
}

struct Screen;

impl Render for Screen {
    fn render(&mut self, _: &mut Window, _: &mut Context<Self>) -> impl IntoElement {
        div().size_full().child(
            canvas(|_, _, _| {}, |_, _, window, cx| {
                let scene = CURRENT.with_borrow(Clone::clone);
                scene.paint(window, cx);
            })
            .size_full(),
        )
    }
}

struct Painter {
    surface: Surface,
    gpu: GpuContext,
    renderer: WgpuRenderer,
}

impl Painter {
    fn new(surface: Surface, size: Size<DevicePixels>) -> gpui::Result<Self> {
        let gpu: GpuContext = Rc::default();
        let config = WgpuSurfaceConfig { size, transparent: false, preferred_present_mode: None };
        let renderer = WgpuRenderer::new(gpu.clone(), &surface, config, None)?;
        Ok(Self { surface, gpu, renderer })
    }
}

impl PlatformHeadlessRenderer for Painter {
    fn render_scene_to_image(&mut self, scene: &Scene, size: Size<DevicePixels>) -> gpui::Result<BgraImage> {
        self.render_scene(scene, size)?;
        BgraImage::from_bgra(1, 1, vec![0; 4])
    }

    fn render_scene(&mut self, scene: &Scene, size: Size<DevicePixels>) -> gpui::Result<()> {
        if self.renderer.viewport_size() != size {
            self.renderer.update_drawable_size(size);
        }
        if self.renderer.device_lost() {
            let _ = &self.gpu;
            self.renderer.recover(&self.surface)?;
        }
        if self.renderer.draw(scene) {
            PRESENTED.set(PRESENTED.get() + 1);
        }
        Ok(())
    }

    fn sprite_atlas(&self) -> Rc<dyn PlatformAtlas> {
        self.renderer.sprite_atlas().clone()
    }

    fn supports_backdrop_effects(&self) -> bool {
        self.renderer.supports_backdrop_effects()
    }
}

fn run(
    surface: Surface,
    fonts: Arc<dyn PlatformTextSystem>,
    extent: Size<Pixels>,
    scale: f32,
    jobs: mpsc::Receiver<Job>,
    done: mpsc::Sender<()>,
) {
    text::install_platform(fonts.clone());
    let device = extent.to_device_pixels(scale);
    let mut cx = TestAppContext::builder()
        .with_text_system(fonts)
        .with_renderer_factory(move || Ok(Some(Box::new(Painter::new(surface.clone(), device)?) as Box<dyn PlatformHeadlessRenderer>)))
        .build();
    cx.update(window::load_fonts);
    let shown: AnyWindowHandle = cx.open_headless_window(extent, |_, cx| cx.new(|_| Screen)).expect("no window").into();
    cx.platform().window(shown).expect("no window").simulate_scale_factor_change(scale);
    let (mut size, mut factor) = (extent, scale);
    let mut drawn = 0u32;
    for job in jobs {
        let began = std::time::Instant::now();
        if job.size != size || job.scale != factor {
            (size, factor) = (job.size, job.scale);
            let pane = cx.platform().window(shown).expect("no window");
            pane.simulate_resize(size);
            pane.simulate_scale_factor_change(factor);
        }
        for (id, block) in job.blocks {
            text::adopt(id, block);
        }
        CURRENT.set(job.scene.scene());
        let dropped = job.dropped;
        cx.update_window(shown, |_, window, cx| {
            for image in dropped {
                cx.drop_image(image, Some(window));
            }
            window.refresh();
            window.draw(cx).clear(cx);
            let _ = window.render_to_image();
        })
        .expect("the window is gone");
        drawn += 1;
        if std::env::var_os("LOOM_APART_STATS").is_some() {
            eprintln!("apart-job {drawn} presented {} us {}", PRESENTED.get(), began.elapsed().as_micros());
        }
        let _ = done.send(());
    }
}
