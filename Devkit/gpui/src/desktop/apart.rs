use super::backstage::{Backstage, Easel};
use super::{stage, text};
use gpui::*;
use loom_x11_surface::Surface;
use raw_window_handle::{HasWindowHandle, RawWindowHandle};
use std::cell::RefCell;
use std::collections::HashMap;
use std::rc::Rc;
use std::sync::{Arc, mpsc};
use std::thread::JoinHandle;

type Began = (u32, std::time::Instant);

struct Job {
    began: Option<Began>,
    scene: stage::Carried,
    size: Size<Pixels>,
    scale: f32,
    blocks: Vec<(u32, Arc<text::Block>)>,
    freed: Vec<u32>,
    dropped: Vec<Arc<RenderImage>>,
    parcels: Vec<stage::Parcel>,
    gone: Vec<u64>,
}

struct Link {
    jobs: Option<mpsc::SyncSender<Job>>,
    drawn: mpsc::Receiver<()>,
    waits: bool,
    thread: Option<JoinHandle<()>>,
    sent: HashMap<u32, Arc<text::Block>>,
    post: stage::Post,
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
    static FREED: RefCell<Vec<u32>> = const { RefCell::new(Vec::new()) };
    static BEGAN: std::cell::Cell<Option<Began>> = const { std::cell::Cell::new(None) };
    static CURRENT: RefCell<stage::Scene> = RefCell::default();
}

pub fn ticked(time: f64, began: std::time::Instant) {
    BEGAN.set(Some(((time * 120.).round() as u32, began)));
}

pub fn began() -> Option<Began> {
    BEGAN.get()
}

pub fn finished(began: Option<Began>) {
    static SAYS: std::sync::LazyLock<bool> = std::sync::LazyLock::new(|| std::env::var_os("LOOM_APART_TIMES").is_some());
    if let Some((step, began)) = began
        && *SAYS
    {
        eprintln!("shown {step} {}", began.elapsed().as_micros());
    }
}

pub fn mode() -> u32 {
    static MODE: std::sync::LazyLock<u32> = std::sync::LazyLock::new(|| std::env::var("LOOM_FLIGHT").ok().and_then(|v| v.parse().ok()).unwrap_or(0));
    *MODE
}

#[inline(never)]
pub fn loom_flight_mark(frame: u32) {
    std::hint::black_box(frame);
}

pub fn on() -> bool {
    mode() == 7
}

pub fn shown(scene: &Scene, required: bool, pane: &dyn PlatformWindow) -> DrawOutcome {
    if on() && running() {
        return DrawOutcome::Presented;
    }
    let outcome = if required { pane.draw(scene) } else { pane.draw_if_changed(scene) };
    finished(began());
    outcome
}

static LACKS_EFFECTS: std::sync::atomic::AtomicBool = std::sync::atomic::AtomicBool::new(false);

pub fn draws_effects() -> bool {
    !LACKS_EFFECTS.load(std::sync::atomic::Ordering::Relaxed)
}

pub fn running() -> bool {
    LINK.with_borrow(Option::is_some)
}

pub fn dropped(image: &Arc<RenderImage>) {
    if on() && running() {
        DROPPED.with_borrow_mut(|all| all.push(image.clone()));
    }
}

pub fn freed(id: u32) {
    if on() && running() {
        FREED.with_borrow_mut(|all| all.push(id));
    }
}

pub fn stop() {
    let link = LINK.take();
    drop(link);
}

pub fn send(window: &Window, scene: &stage::Scene, size: Size<Pixels>) {
    LINK.with_borrow_mut(|link| {
        let link = link.get_or_insert_with(|| start(window, size));
        let freed = FREED.take();
        for id in &freed {
            link.sent.remove(id);
        }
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
        let (scene, lost) = scene.carried(&mut link.post);
        if lost > 0 && std::env::var_os("LOOM_APART_LOST").is_some() {
            eprintln!("apart: {lost} effect items left out");
        }
        let job = Job { began: began(), scene, size, scale: window.scale_factor(), blocks, freed, dropped: DROPPED.take(), parcels: std::mem::take(&mut link.post.fresh), gone: std::mem::take(&mut link.post.gone) };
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
    Link { jobs: Some(jobs), drawn, waits: std::env::var_os("LOOM_APART_WAIT").is_some(), thread: Some(thread), sent: HashMap::new(), post: stage::Post::default() }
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

fn run(
    surface: Surface,
    fonts: Arc<dyn PlatformTextSystem>,
    extent: Size<Pixels>,
    scale: f32,
    jobs: mpsc::Receiver<Job>,
    done: mpsc::Sender<()>,
) {
    text::install_platform(fonts.clone());
    let easel = Easel::new(surface, extent, scale).expect("no renderer");
    LACKS_EFFECTS.store(!easel.draws_effects(), std::sync::atomic::Ordering::Relaxed);
    let (platform, turns) = Backstage::new(easel.clone(), fonts);
    let app = Application::with_platform(Rc::new(platform)).run_embedded(|_| {});
    let options = WindowOptions { window_bounds: Some(WindowBounds::Windowed(Bounds::new(Point::default(), extent))), focus: false, ..Default::default() };
    let shown: AnyWindowHandle = app.open_window(options, |_, cx| cx.new(|_| Screen)).expect("no window").into();
    turns.run();
    let stats = std::env::var_os("LOOM_APART_STATS").is_some();
    let mut drawn = 0u32;
    let mut shelf = stage::Shelf::default();
    loop {
        let job = match jobs.recv_timeout(turns.rest()) {
            Ok(job) => job,
            Err(mpsc::RecvTimeoutError::Timeout) => {
                turns.run();
                continue;
            }
            Err(mpsc::RecvTimeoutError::Disconnected) => break,
        };
        let began = std::time::Instant::now();
        easel.fit(job.size, job.scale);
        for ticket in &job.gone {
            shelf.remove(ticket);
        }
        shelf.extend(job.parcels.into_iter().map(stage::Parcel::open));
        CURRENT.set(job.scene.scene(&shelf));
        for id in job.freed {
            text::release(id);
        }
        for (id, block) in job.blocks {
            text::adopt(id, block);
        }
        let dropped = job.dropped;
        if !dropped.is_empty() {
            app.update(|cx| {
                shown.update(cx, |_, window, cx| {
                    for image in dropped {
                        cx.drop_image(image, Some(window));
                    }
                })
            })
            .expect("the window is gone");
        }
        easel.frame();
        finished(job.began);
        turns.run();
        drawn += 1;
        if stats {
            eprintln!("apart-job {drawn} presented {} us {}", easel.presented.get(), began.elapsed().as_micros());
        }
        let _ = done.send(());
    }
    drop(app);
}
