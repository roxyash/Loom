use super::{
    system::{Easel, Open},
    *,
};
use crate::desktop::{
    media::{Draw, tests::exclusive},
    surface,
    window::{forget, install_hooks, loom_host_redraw, screen_view},
};
use gpui::{
    AppContext, BgraImage, Bounds, DevicePixels, GpuSpecs, HeadlessAtlas, ImageFrame, NoopTextSystem, PlatformAtlas, Point, RenderImage, RequestFrameOptions, Scene,
    TestAppContext, VisualTestContext, point, px, size,
};
use std::{
    io,
    sync::{Condvar, Mutex},
    thread::ThreadId,
    time::Instant,
};

#[derive(Default)]
struct Sheets {
    drawn: Vec<(f32, usize)>,
    fitted: Vec<Size<DevicePixels>>,
    threads: Vec<ThreadId>,
    refuses: usize,
    is_held: bool,
    is_broken: bool,
}

#[derive(Default)]
struct Paper {
    sheets: Mutex<Sheets>,
    changed: Condvar,
}

impl Paper {
    fn change(&self, change: impl FnOnce(&mut Sheets)) {
        change(&mut self.sheets.lock().unwrap());
        self.changed.notify_all();
    }

    fn drawn(&self) -> Vec<(f32, usize)> {
        self.sheets.lock().unwrap().drawn.clone()
    }

    fn widths(&self) -> Vec<f32> {
        self.drawn().iter().map(|(width, _)| *width).collect()
    }

    fn await_drawings(&self, count: usize) {
        let sheets = self.sheets.lock().unwrap();
        let (sheets, _) = self.changed.wait_timeout_while(sheets, LONGEST_FRAME, |sheets| sheets.drawn.len() < count).unwrap();
        assert!(sheets.drawn.len() >= count, "{:?}", sheets.drawn);
    }
}

struct Painter {
    paper: Arc<Paper>,
    atlas: Rc<HeadlessAtlas>,
}

impl Easel for Painter {
    fn draw(&self, scene: &Scene) -> DrawOutcome {
        let width = scene.quads.first().map_or(0., |quad| quad.bounds.size.width.as_f32());
        self.paper.change(|sheets| {
            sheets.drawn.push((width, scene.polychrome_sprites.len()));
            sheets.threads.push(thread::current().id());
        });
        let sheets = self.paper.sheets.lock().unwrap();
        let mut sheets = self.paper.changed.wait_while(sheets, |sheets| sheets.is_held).unwrap();
        assert!(!std::mem::take(&mut sheets.is_broken), "broken painter");
        if sheets.refuses > 0 {
            sheets.refuses -= 1;
            return DrawOutcome::Deferred;
        }
        DrawOutcome::Presented
    }

    fn fit(&self, size: Size<DevicePixels>) {
        self.paper.change(|sheets| sheets.fitted.push(size));
    }

    fn atlas(&self) -> Rc<dyn PlatformAtlas> {
        self.atlas.clone()
    }

    fn specs(&self) -> Option<GpuSpecs> {
        None
    }

    fn draws_effects(&self) -> bool {
        true
    }

    fn draws_subpixels(&self) -> bool {
        false
    }
}

fn extent() -> Size<Pixels> {
    size(px(480.), px(320.))
}

#[derive(Default)]
struct Below {
    paper: Arc<Paper>,
    needs_main: bool,
    fitted: RefCell<Vec<(Size<Pixels>, f32, usize)>>,
    presented: Cell<u32>,
    is_abandoned: Cell<bool>,
}

impl Mount for Rc<Below> {
    fn fit(&self, size: Size<Pixels>, scale: f32) {
        self.fitted.borrow_mut().push((size, scale, self.paper.drawn().len()));
    }

    fn needs_main(&self) -> bool {
        self.needs_main
    }

    fn main_presented(&self) {
        self.presented.set(self.presented.get() + 1);
    }

    fn abandon(self: Box<Self>) {
        self.is_abandoned.set(true);
    }
}

fn start(mount: Box<dyn Mount>, open: Open) -> Option<Link> {
    Link::start(|_| Some(Place { mount, open }), extent(), 1., Arc::new(NoopTextSystem))
}

fn painter_above(below: &Rc<Below>) -> Link {
    let paper = Arc::clone(&below.paper);
    start(Box::new(Rc::clone(below)), Box::new(move |_| Ok(Rc::new(Painter { paper, atlas: Rc::default() })))).unwrap()
}

fn painter() -> (Arc<Paper>, Link) {
    let below = Rc::<Below>::default();
    (Arc::clone(&below.paper), painter_above(&below))
}

fn sheet(width: u32, photos: &[&Arc<RenderImage>]) -> Sheet {
    stage::begin(Bounds::new(Point::default(), extent()), 1.);
    stage::loom_quad(0., 0., width as f32, 10., 0., 0., 0., 0., 0xff00_00ff, 0., 0);
    for (at, photo) in photos.iter().enumerate() {
        let place = Bounds::new(point(px(at as f32 * 40.), px(100.)), size(px(20.), px(20.)));
        stage::image(Draw::whole(place, Arc::clone(photo)));
    }
    Sheet { scene: stage::end(), size: extent(), scale: 1., dropped: Vec::new() }
}

fn photo() -> Arc<RenderImage> {
    let image = BgraImage::keep_premultiplied(4, 4, vec![255; 64]).unwrap();
    Arc::new(RenderImage::from_frames([ImageFrame { image, delay: Duration::ZERO }]))
}

fn send(link: &Link, width: u32, photos: &[&Arc<RenderImage>]) {
    assert!(link.send(sheet(width, photos)));
}

fn show(link: &Link, width: u32) {
    send(link, width, &[]);
    assert!(link.slot.wait(link.slot.last(), LONGEST_FRAME));
}

#[test]
fn a_slow_painter_never_makes_main_wait_and_shows_the_newest_frame() {
    let _guard = exclusive();
    let (paper, link) = painter();
    show(&link, 1);
    paper.change(|sheets| sheets.is_held = true);
    send(&link, 2, &[]);
    paper.await_drawings(2);
    let began = Instant::now();
    for width in 3..=200 {
        send(&link, width, &[]);
        assert!(link.slot.is_busy(TICK));
    }
    assert!(began.elapsed() < LONGEST_RESIZE * 50);
    assert_eq!(paper.widths(), [1., 2.]);
    paper.change(|sheets| sheets.is_held = false);
    assert!(link.slot.wait(200, LONGEST_FRAME));
    assert_eq!(paper.widths(), [1., 2., 200.]);
    stage::reset();
}

#[test]
fn a_photo_that_came_with_a_replaced_frame_is_shown_by_the_next_one() {
    let _guard = exclusive();
    let (paper, link) = painter();
    show(&link, 1);
    paper.change(|sheets| sheets.is_held = true);
    send(&link, 2, &[]);
    paper.await_drawings(2);
    let [stays, goes] = [photo(), photo()];
    send(&link, 3, &[&stays, &goes]);
    send(&link, 4, &[&stays]);
    stage::reset();
    assert_eq!(Arc::strong_count(&goes), 1);
    paper.change(|sheets| sheets.is_held = false);
    assert!(link.slot.wait(4, LONGEST_FRAME));
    assert_eq!(paper.drawn(), [(1., 0), (2., 0), (4., 1)]);
}

#[test]
fn closing_a_window_frees_the_frame_that_waits_and_the_one_that_is_painted() {
    let _guard = exclusive();
    let (paper, link) = painter();
    show(&link, 1);
    paper.change(|sheets| sheets.is_held = true);
    let [painted, waiting] = [photo(), photo()];
    send(&link, 2, &[&painted]);
    paper.await_drawings(2);
    send(&link, 3, &[&waiting]);
    stage::reset();
    assert_eq!(Arc::strong_count(&waiting), 2);
    link.slot.close();
    assert_eq!(Arc::strong_count(&waiting), 1);
    paper.change(|sheets| sheets.is_held = false);
    drop(link);
    assert_eq!(Arc::strong_count(&painted), 1);
    assert_eq!(Arc::strong_count(&paper), 1);
    assert_eq!(paper.widths(), [1., 2.]);
}

#[test]
fn all_windows_have_one_painter_until_the_last_one_closes() {
    let _guard = exclusive();
    let threads = |papers: [&Paper; 2]| papers.map(|paper| paper.sheets.lock().unwrap().threads.clone());
    let (first, left) = painter();
    let (second, right) = painter();
    show(&left, 1);
    show(&right, 2);
    assert_eq!((first.widths(), second.widths()), (vec![1.], vec![2.]));
    let [one, other] = threads([&first, &second]);
    assert_eq!(one, other);
    drop(left);
    assert_eq!(Arc::strong_count(&first), 1);
    show(&right, 3);
    drop(right);
    assert_eq!(second.widths(), [2., 3.]);
    assert!(STUDIO.with_borrow(Weak::upgrade).is_none());
    let (third, again) = painter();
    show(&again, 4);
    assert_ne!(threads([&third, &third])[0], one);
    stage::reset();
}

#[test]
fn a_window_that_is_refused_leaves_the_others_painted() {
    let _guard = exclusive();
    let (paper, link) = painter();
    show(&link, 1);
    assert!(start(Box::new(Rc::<Below>::default()), Box::new(|_| Err(io::Error::other("no surface").into()))).is_none());
    show(&link, 2);
    paper.change(|sheets| sheets.is_broken = true);
    let (_, other) = painter();
    send(&other, 3, &[]);
    assert!(other.slot.wait(1, LONGEST_FRAME));
    link.send(sheet(4, &[]));
    assert!(!link.slot.wait(3, LONGEST_FRAME));
    assert!(!other.slot.wait(9, LONGEST_FRAME));
    assert!(other.slot.is_closed());
    stage::reset();
}

#[test]
fn a_painter_that_stays_in_a_drawing_does_not_keep_the_window_open() {
    let _guard = exclusive();
    for is_held in [false, true] {
        let below = Rc::<Below>::default();
        let link = painter_above(&below);
        show(&link, 1);
        below.paper.change(|sheets| sheets.is_held = is_held);
        send(&link, 2, &[]);
        below.paper.await_drawings(2);
        let began = Instant::now();
        drop(link);
        assert_eq!((below.is_abandoned.get(), began.elapsed() >= LONGEST_END), (is_held, is_held));
        assert!(began.elapsed() < LONGEST_END * 2);
        let (next, other) = painter();
        show(&other, 3);
        assert_eq!(next.widths(), [3.]);
        below.paper.change(|sheets| sheets.is_held = false);
    }
    stage::reset();
}

#[test]
fn a_picture_the_screen_refused_is_offered_again() {
    let _guard = exclusive();
    let (paper, link) = painter();
    paper.change(|sheets| sheets.refuses = 2);
    show(&link, 5);
    assert_eq!(paper.widths(), [5., 5., 5.]);
    stage::reset();
}

#[test]
fn a_new_size_reaches_the_painter_before_the_frame_of_that_size() {
    let _guard = exclusive();
    let (paper, link) = painter();
    show(&link, 1);
    let sheet = Sheet { size: size(px(500.), px(300.)), scale: 2., ..sheet(2, &[]) };
    assert!(link.send(sheet));
    assert!(link.slot.wait(2, LONGEST_FRAME));
    assert_eq!(paper.sheets.lock().unwrap().fitted, [size(DevicePixels(1000), DevicePixels(600))]);
    assert_eq!(paper.widths(), [1., 4.]);
    stage::reset();
}

#[test]
fn an_uncovered_window_is_painted_again_unless_a_new_frame_came() {
    let _guard = exclusive();
    let (paper, link) = painter();
    let id = WindowId::default();
    show(&link, 1);
    keep(id, Some(link));
    requested(id, false, || {});
    requested(id, true, || {});
    paper.await_drawings(2);
    requested(id, true, || {
        with_link(id, |link| show(link, 2));
    });
    assert!(is_running(id));
    close(id);
    assert!(!is_running(id));
    assert_eq!(paper.widths(), [1., 1., 2.]);
    stage::reset();
}

#[test]
fn a_window_without_a_surface_for_the_thread_gets_no_link() {
    assert!(start(Box::new(Rc::<Below>::default()), Box::new(|_| Err(io::Error::other("no surface").into()))).is_none());
}

#[test]
fn main_makes_room_before_it_sends_a_frame_of_a_new_size() {
    let _guard = exclusive();
    let below = Rc::<Below>::default();
    let link = painter_above(&below);
    let wide = size(px(500.), px(300.));
    show(&link, 1);
    show(&link, 2);
    for (number, scale) in [(3, 1.), (4, 2.)] {
        assert!(link.send(Sheet { size: wide, scale, ..sheet(number, &[]) }));
        assert!(link.slot.wait(u64::from(number), LONGEST_FRAME));
    }
    assert_eq!(*below.fitted.borrow(), [(extent(), 1., 0), (wide, 1., 2), (wide, 2., 3)]);
    stage::reset();
}

#[test]
fn main_presents_once_a_tick_below_a_painter_that_needs_it() {
    let _guard = exclusive();
    for needs_main in [false, true] {
        let below = Rc::new(Below { needs_main, ..Below::default() });
        let link = painter_above(&below);
        let id = WindowId::default();
        show(&link, 1);
        keep(id, Some(link));
        let drawn = Cell::new(0);
        let draw = || {
            drawn.set(drawn.get() + 1);
            DrawOutcome::Unchanged
        };
        assert!(!awaits_main(id));
        requested(id, false, || {
            assert_eq!(awaits_main(id), needs_main);
            assert_eq!(present_below(id, draw), if needs_main { DrawOutcome::Unchanged } else { DrawOutcome::Presented });
            assert!(!awaits_main(id));
        });
        requested(id, false, || {});
        assert!(!awaits_main(id));
        assert_eq!([drawn.get(), below.presented.get()], [u32::from(needs_main); 2]);
        with_link(id, |link| link.slot.close());
        requested(id, false, || assert!(!awaits_main(id)));
        close(id);
    }
    stage::reset();
}

#[test]
fn main_begins_a_frame_only_when_the_last_one_was_taken() {
    thread_local! {
        static FRAMES: Cell<u32> = const { Cell::new(0) };
    }
    extern "C" fn frame(_: f32, _: f32, _: f32, _: f64) {
        FRAMES.set(FRAMES.get() + 1);
        stage::loom_quad(0., 0., FRAMES.get() as f32, 10., 0., 0., 0., 0., 0xff00_00ff, 0., 0);
        loom_host_redraw();
    }
    extern "C" fn mouse(_: u32, _: f32, _: f32, _: u32, _: u32, _: u32) {}
    extern "C" fn scroll(_: f32, _: f32, _: f32, _: f32, _: bool) {}
    extern "C" fn key(_: u32, _: u32, _: u32) {}

    let _guard = exclusive();
    forget();
    surface::recycle();
    FRAMES.set(0);
    install_hooks(frame, mouse, scroll, key);
    let mut cx = TestAppContext::builder().with_text_system(gpui_platform::current_text_system()).build();
    let handle = cx.open_window(extent(), screen_view);
    let mut visual = VisualTestContext::from_window(handle.into(), &cx);
    visual.update(|window, _| window.activate_window());
    visual.run_until_parked();
    let id = handle.window_id();
    let (paper, link) = painter();
    keep(id, Some(link));
    let tick = || {
        visual.platform_window().simulate_scheduled_frame();
        visual.run_until_parked();
    };
    let is_shown = || with_link(id, |link| link.slot.wait(link.slot.last(), LONGEST_FRAME)) == Some(true);

    for _ in 0..3 {
        tick();
        assert!(is_shown());
    }
    let shown = FRAMES.get();
    assert_eq!(paper.widths().last(), Some(&(shown as f32 * 2.)));

    paper.change(|sheets| sheets.is_held = true);
    for _ in 0..20 {
        tick();
    }
    let begun = FRAMES.get() - shown;
    assert!((1..=2).contains(&begun), "{begun}");
    paper.change(|sheets| sheets.is_held = false);
    assert!(is_shown());
    assert_eq!(paper.widths().last(), Some(&(FRAMES.get() as f32 * 2.)));

    let shown = FRAMES.get();
    tick();
    assert_eq!(FRAMES.get(), shown + 1);

    with_link(id, |link| link.slot.close());
    for _ in 0..3 {
        tick();
    }
    assert!(LINKS.with_borrow(|links| links[&id].is_none()));
    assert!(FRAMES.get() > shown + 1);
    drop(visual);
    drop(cx);
    close(id);
    forget();
    surface::recycle();
}

#[test]
fn the_thread_is_used_only_after_the_host_asks_for_it() {
    assert!(!IS_ASKED.get());
    assert_eq!(loom_host_use_render_thread(), system::HAS_STEP);
    assert_eq!(is_wanted(), system::HAS_STEP);
    IS_ASKED.set(false);
}

#[test]
fn a_painter_that_panics_gives_the_window_back_to_main() {
    let _guard = exclusive();
    let (paper, link) = painter();
    show(&link, 1);
    paper.sheets.lock().unwrap().is_broken = true;
    link.send(sheet(2, &[]));
    let began = Instant::now();
    assert!(!link.slot.wait(2, LONGEST_FRAME));
    assert!(began.elapsed() < LONGEST_FRAME);
    assert!(link.slot.is_closed());
    assert!(!link.send(sheet(3, &[])));
    let id = WindowId::default();
    keep(id, Some(link));
    assert!(!is_running(id));
    close(id);
    stage::reset();
}

#[test]
fn an_uncovered_window_shows_its_last_frame_after_the_painter_ended() {
    extern "C" fn frame(_: f32, _: f32, _: f32, _: f64) {
        stage::loom_quad(0., 0., 400., 300., 0., 0., 0., 0., 0xff00_00ff, 0., 0);
    }
    extern "C" fn mouse(_: u32, _: f32, _: f32, _: u32, _: u32, _: u32) {}
    extern "C" fn scroll(_: f32, _: f32, _: f32, _: f32, _: bool) {}
    extern "C" fn key(_: u32, _: u32, _: u32) {}

    let _guard = exclusive();
    forget();
    surface::recycle();
    install_hooks(frame, mouse, scroll, key);
    let mut cx = TestAppContext::builder()
        .with_text_system(gpui_platform::current_text_system())
        .with_renderer_factory(|| Ok(Some(Box::new(gpui_renderer_cpu::CpuHeadlessRenderer::new()))))
        .build();
    let handle = cx.open_headless_window(extent(), |window, cx| cx.new(|cx| screen_view(window, cx))).unwrap();
    let mut visual = VisualTestContext::from_window(handle.into(), &cx);
    let id = handle.window_id();
    let mut draw = |cx: &mut VisualTestContext| {
        cx.update(|window, cx| {
            window.refresh();
            window.draw(cx).clear(cx);
        })
    };
    let red = |cx: &mut VisualTestContext| {
        let bytes = cx.update(|window, _| window.render_to_image().unwrap().into_bytes());
        bytes.chunks(4).filter(|pixel| *pixel == [0, 0, 255, 255]).count()
    };
    draw(&mut visual);
    let whole = red(&mut visual);
    assert!(whole > 100_000, "{whole}");

    let (_paper, link) = painter();
    keep(id, Some(link));
    draw(&mut visual);
    assert_eq!(with_link(id, |link| link.slot.last()), Some(1));
    with_link(id, |link| link.slot.close());
    assert!(!is_running(id));
    let asked = || host::Pane::whole(id, RequestFrameOptions { require_presentation: true, ..RequestFrameOptions::default() }).force_render;
    let is_asked = asked();
    if is_asked {
        draw(&mut visual);
    }
    let shown = red(&mut visual);
    let is_asked_again = asked();
    drop(visual);
    drop(cx);
    close(id);
    forget();
    surface::recycle();
    assert_eq!((is_asked, is_asked_again, shown), (true, false, whole));
}
