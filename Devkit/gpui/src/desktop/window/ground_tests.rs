use super::*;
use crate::desktop::{group, media::tests::exclusive, stage::*};
use gpui::{AnyWindowHandle, RequestFrameOptions, TestAppContext};

#[derive(Clone, Copy, Debug, PartialEq)]
struct Look {
    bar: u32,
    tile: Option<(u32, u32)>,
    stop: u32,
    cover: Option<u32>,
    is_grouped: bool,
    cursor: u32,
    photo: Option<usize>,
}

const PLAIN: Look = Look { bar: 0xff3b30ff, tile: None, stop: 0x34c759ff, cover: None, is_grouped: false, cursor: 0, photo: None };
const TILES: u32 = 70;

thread_local! {
    static LOOK: Cell<Look> = const { Cell::new(PLAIN) };
    static PHOTOS: [std::sync::Arc<gpui::RenderImage>; 2] = [40, 200].map(|shade| {
        let image = gpui::BgraImage::from_bgra(1, 1, vec![shade, 90, 10, 255]).unwrap();
        std::sync::Arc::new(gpui::RenderImage::from_frames([gpui::ImageFrame { image, delay: Duration::ZERO }]))
    });
}

extern "C" fn draw(_: f32, _: f32, _: f32, _: f64) {
    let look = LOOK.get();
    loom_quad(0., 0., 120., 90., 0., 0., 0., 0., 0x1c2733ff, 0., 0);
    for at in 0..TILES {
        if look.cover == Some(at) {
            loom_quad(0., 0., 120., 90., 0., 0., 0., 0., 0x445566ff, 0., 0);
        }
        let color = look.tile.filter(|tile| tile.0 == at).map_or(0x3390ecff + (at << 10), |tile| tile.1);
        let (x, y) = ((at % 12 * 10) as f32, (at / 12 * 10) as f32);
        if at == 5 {
            loom_gradient(90.);
            loom_gradient_stop(0., look.stop);
            loom_gradient_stop(1., 0x000000ff);
        }
        loom_quad(x, y, 9., 9., 2., 2., 2., 2., color, 0., 0);
    }
    if look.is_grouped && loom_group_begin(0., 60., 60., 20., true) {
        loom_quad(5., 62., 30., 14., 0., 0., 0., 0., 0xffcc00ff, 0., 0);
        loom_quad(20., 66., 30., 14., 0., 0., 0., 0., look.bar, 0., 0);
        loom_group_end(1, 0.5);
    }
    loom_quad(80., 20., 24., 24., 0., 0., 0., 0., 0xffff00ff, 0., 0);
    if let Some(photo) = look.photo {
        let place = Bounds::new(gpui::point(px(80.), px(20.)), size(px(24.), px(24.)));
        PHOTOS.with(|photos| image(media::Draw::whole(place, std::sync::Arc::clone(&photos[photo]))));
    }
    loom_quad(4., 70., 100., 12., 6., 6., 6., 6., look.bar, 0., 0);
    loom_cursor(look.cursor);
}

extern "C" fn mouse(_: u32, _: f32, _: f32, _: u32, _: u32, _: u32) {}
extern "C" fn scroll(_: f32, _: f32, _: f32, _: f32, _: bool) {}
extern "C" fn key(_: u32, _: u32, _: u32) {}

struct Stand {
    cx: TestAppContext,
    window: AnyWindowHandle,
}

impl Stand {
    fn new(look: Look, scale: f32) -> Self {
        forget();
        surface::recycle();
        LOOK.set(look);
        install_hooks(draw, mouse, scroll, key);
        let cx = TestAppContext::builder().with_text_system(gpui_platform::current_text_system()).with_renderer_factory(gpui_platform::current_headless_renderer).build();
        let window: AnyWindowHandle = cx.open_headless_window(size(px(120.), px(90.)), screen).unwrap().into();
        cx.platform().window(window).unwrap().simulate_scale_factor_change(scale);
        let mut stand = Self { cx, window };
        stand.repaint();
        stand
    }

    fn repaint(&mut self) {
        self.cx.update_window(self.window, |_, window, cx| {
            window.refresh();
            window.draw(cx).clear(cx);
        }).unwrap();
    }

    fn show(&mut self, look: Look) -> Vec<u8> {
        LOOK.set(look);
        loom_host_redraw();
        self.cx.update_window(self.window, |_, window, cx| settle(window, cx)).unwrap();
        self.cx.platform().window(self.window).unwrap().simulate_frame_request(RequestFrameOptions { bypass_inactive_throttling: true, ..Default::default() });
        self.cx.run_until_parked();
        self.cx.update_window(self.window, |_, window, _| window.render_to_image().unwrap().into_bytes()).unwrap()
    }
}

impl Drop for Stand {
    fn drop(&mut self) {
        forget();
        surface::recycle();
    }
}

fn ground() -> Option<Rc<stage::Ground>> {
    SHOWN.with_borrow(|shown| shown.as_ref()?.ground.clone())
}

fn fresh(look: Look, scale: f32) -> Vec<u8> {
    Stand::new(look, scale).show(look)
}

#[test]
fn a_kept_ground_shows_what_a_whole_frame_shows() {
    let _guard = exclusive();
    let bar = |bar| Look { bar, ..PLAIN };
    let films: [&[(Look, bool)]; 7] = [
        &[(bar(0x00ff00ff), true), (bar(0x0000ffff), true), (Look { tile: Some((30, 0xffffffff)), ..PLAIN }, false), (Look { tile: Some((30, 0xffffffff)), ..bar(0x00ffffff) }, true)],
        &[(bar(0x00ff00ff), true), (Look { tile: Some((60, 0xffffffff)), ..PLAIN }, true), (Look { tile: Some((61, 0xffffffff)), ..PLAIN }, true), (PLAIN, true)],
        &[(bar(0x00ff00ff), true), (Look { stop: 0xffffffff, ..bar(0x0000ffff) }, false), (Look { stop: 0xffffffff, ..PLAIN }, true)],
        &[(Look { is_grouped: true, ..PLAIN }, true), (Look { is_grouped: true, ..bar(0x00ff00ff) }, true), (Look { is_grouped: true, ..bar(0x0000ffff) }, true), (PLAIN, true)],
        &[(Look { cover: Some(40), ..PLAIN }, false), (Look { cover: Some(40), ..bar(0x00ff00ff) }, false), (bar(0x0000ffff), false)],
        &[(Look { photo: Some(0), ..PLAIN }, true), (Look { photo: Some(1), ..PLAIN }, true), (PLAIN, true), (Look { photo: Some(0), ..PLAIN }, true)],
        &[(Look { cover: Some(4), ..PLAIN }, false), (Look { cover: Some(4), ..bar(0x00ff00ff) }, true), (Look { cover: Some(4), ..bar(0x0000ffff) }, true)],
    ];
    for scale in [1., 2.] {
        for (film, looks) in films.iter().enumerate() {
            let whole: Vec<_> = looks.iter().map(|(look, _)| fresh(*look, scale)).collect();
            let mut stand = Stand::new(PLAIN, scale);
            for (at, ((look, keeps), whole)) in looks.iter().zip(whole).enumerate() {
                assert!(stand.show(*look) == whole, "film {film}, frame {at} at {scale}");
                assert_eq!(ground().is_some(), *keeps, "film {film}, frame {at} at {scale}");
            }
        }
    }
}

#[test]
fn a_ground_is_kept_while_the_start_stays_the_same() {
    let _guard = exclusive();
    let mut stand = Stand::new(PLAIN, 1.);
    stand.show(Look { bar: 1, ..PLAIN });
    let first = ground().unwrap();
    for bar in 2..6 {
        stand.show(Look { bar, ..PLAIN });
        assert!(Rc::ptr_eq(&first, &ground().unwrap()));
    }
    stand.show(Look { bar: 7, tile: Some((60, 0xffffffff)), ..PLAIN });
    assert!(!Rc::ptr_eq(&first, &ground().unwrap()));
}

#[test]
fn a_frame_over_a_kept_ground_gives_back_the_pictures_of_groups() {
    let _guard = exclusive();
    let mut stand = Stand::new(PLAIN, 1.);
    stand.show(Look { bar: 1, ..PLAIN });
    let drawn = group::draw_one();
    stand.show(Look { bar: 2, ..PLAIN });
    assert!(ground().is_some());
    assert!(Rc::ptr_eq(&drawn, &group::draw_one()));
}

#[test]
fn a_new_cursor_alone_is_a_new_frame() {
    let _guard = exclusive();
    let mut stand = Stand::new(PLAIN, 1.);
    let frames = surface::snapshot().frames;
    stand.show(PLAIN);
    assert_eq!(surface::snapshot().frames, frames);
    stand.show(Look { cursor: 1, ..PLAIN });
    assert_eq!(surface::snapshot().frames, frames + 1);
}

#[test]
fn nothing_is_kept_while_a_screen_reader_listens() {
    let _guard = exclusive();
    let mut stand = Stand::new(PLAIN, 1.);
    stand.show(Look { bar: 1, ..PLAIN });
    assert!(ground().is_some());
    gpui::VisualTestContext::from_window(stand.window, &stand.cx).simulate_accessibility_activation();
    stand.repaint();
    for bar in 2..5 {
        stand.show(Look { bar, ..PLAIN });
        assert!(ground().is_none());
    }
}
