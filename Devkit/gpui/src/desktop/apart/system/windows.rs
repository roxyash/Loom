use super::{Easel, Mount, Open, Place, Repaint};
use crate::desktop::processes;
use gpui::{DevicePixels, DrawOutcome, GpuSpecs, Pixels, PlatformAtlas, Scene, Size, Window, WindowBackgroundAppearance, get_gamma_correction_ratios};
use gpui_renderer_d3d11::{D3D11Renderer, D3D11Session, FontRenderingParams};
use raw_window_handle::{HasWindowHandle, RawWindowHandle};
use std::{
    cell::RefCell,
    rc::Rc,
    sync::{Arc, Mutex, PoisonError},
};
use windows::Win32::Foundation::HWND;
use winsafe::{HwndPlace, POINT, SIZE, co, gui::WindowMessageOnly, prelude::*};

const GAMMA: f32 = 1.8;
const GRAYSCALE_CONTRAST: f32 = 1.;
const SUBPIXEL_CONTRAST: f32 = 0.5;

struct Canvas {
    check: RefCell<Box<dyn FnMut() -> gpui::Result<()>>>,
    replaced: Arc<Mutex<Option<D3D11Session>>>,
    renderer: RefCell<D3D11Renderer>,
}

impl Canvas {
    fn open(window: HWND, size: Size<DevicePixels>, repaint: Repaint) -> gpui::Result<Self> {
        let fonts = FontRenderingParams {
            gamma_ratios: get_gamma_correction_ratios(GAMMA),
            grayscale_enhanced_contrast: GRAYSCALE_CONTRAST,
            subpixel_enhanced_contrast: SUBPIXEL_CONTRAST,
            is_bgr: false,
        };
        let session = D3D11Session::new(false)?;
        let mut renderer = session.create_renderer(window, fonts)?;
        renderer.on_effects_ready(repaint);
        renderer.resize(size);
        let replaced = Arc::<Mutex<Option<D3D11Session>>>::default();
        let check = session.device_monitor({
            let replaced = Arc::clone(&replaced);
            move |session: &D3D11Session| *replaced.lock().unwrap_or_else(PoisonError::into_inner) = Some(session.clone())
        });
        Ok(Self { check: RefCell::new(Box::new(check)), replaced, renderer: RefCell::new(renderer) })
    }

    fn present(&self, scene: &Scene) -> gpui::Result<bool> {
        (self.check.borrow_mut())()?;
        let mut renderer = self.renderer.borrow_mut();
        let mut replaced = self.replaced.lock().unwrap_or_else(PoisonError::into_inner);
        if let Some(session) = &*replaced {
            session.recover_renderer(&mut renderer)?;
            renderer.mark_drawable();
            *replaced = None;
            return Ok(false);
        }
        renderer.draw(scene, WindowBackgroundAppearance::Opaque)?;
        if renderer.holds_frame() {
            renderer.draw(scene, WindowBackgroundAppearance::Opaque)?;
        }
        Ok(!renderer.holds_frame())
    }
}

impl Easel for Canvas {
    fn draw(&self, scene: &Scene) -> DrawOutcome {
        match self.present(scene) {
            Ok(true) => DrawOutcome::Presented,
            Ok(false) => DrawOutcome::Deferred,
            Err(e) => {
                eprintln!("Loom render thread: {e:#}");
                DrawOutcome::Deferred
            }
        }
    }

    fn fit(&self, size: Size<DevicePixels>) {
        self.renderer.borrow_mut().resize(size);
    }

    fn atlas(&self) -> Rc<dyn PlatformAtlas> {
        self.renderer.borrow().sprite_atlas()
    }

    fn specs(&self) -> Option<GpuSpecs> {
        self.renderer.borrow().gpu_specs().ok()
    }

    fn draws_effects(&self) -> bool {
        self.renderer.borrow().supports_backdrop_effects()
    }

    fn draws_subpixels(&self) -> bool {
        true
    }
}

struct Child(WindowMessageOnly);

impl Child {
    fn cover(parent: &winsafe::HWND, size: Size<DevicePixels>) -> Option<Self> {
        let child = Self(WindowMessageOnly::new(None));
        let window = child.0.hwnd();
        window.set_style(co::WS::CHILD | co::WS::CLIPSIBLINGS | co::WS::DISABLED);
        window.set_style_ex(co::WS_EX::NOPARENTNOTIFY);
        let _ = window.SetParent(parent);
        let flags = co::SWP::FRAMECHANGED | co::SWP::NOACTIVATE | co::SWP::SHOWWINDOW;
        window.SetWindowPos(HwndPlace::Place(co::HWND_PLACE::BOTTOM), POINT::default(), sides(size), flags).ok()?;
        (window.GetAncestor(co::GA::PARENT)? == *parent).then_some(child)
    }
}

impl Mount for Child {
    fn fit(&self, size: Size<Pixels>, scale: f32) {
        let flags = co::SWP::NOACTIVATE | co::SWP::NOMOVE | co::SWP::NOZORDER;
        let _ = self.0.hwnd().SetWindowPos(HwndPlace::None, POINT::default(), sides(size.to_device_pixels(scale)), flags);
    }
}

impl Drop for Child {
    fn drop(&mut self) {
        let _ = self.0.hwnd().DestroyWindow();
    }
}

fn sides(size: Size<DevicePixels>) -> SIZE {
    SIZE::with(size.width.0, size.height.0)
}

pub fn open(window: &Window, size: Size<DevicePixels>, repaint: Repaint) -> Option<Place> {
    let RawWindowHandle::Win32(handle) = HasWindowHandle::window_handle(window).ok()?.as_raw() else { return None };
    let parent = processes::find(handle.hwnd.get() as u64)?;
    let child = Child::cover(&parent, size)?;
    let above = child.0.hwnd().ptr() as usize;
    let open: Open = Box::new(move |size| Ok(Rc::new(Canvas::open(HWND(above as _), size, repaint)?)));
    Some(Place { mount: Box::new(child), open })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::desktop::window::screen;
    use gpui::{WindowOptions, px, size};
    use std::{cell::Cell, thread};

    #[test]
    fn a_child_covers_the_window_takes_no_input_and_goes_with_its_mount() {
        let main = WindowMessageOnly::new(None);
        let child = Child::cover(main.hwnd(), size(DevicePixels(480), DevicePixels(320))).unwrap();
        let sides = || {
            let area = child.0.hwnd().GetClientRect().unwrap();
            (area.right, area.bottom)
        };
        assert_eq!(sides(), (480, 320));
        assert!(!child.0.hwnd().IsWindowEnabled());
        child.fit(size(px(300.), px(200.)), 2.);
        assert_eq!(sides(), (600, 400));
        assert_eq!(main.hwnd().GetWindow(co::GW::CHILD).ok().as_ref(), Some(child.0.hwnd()));
        drop(child);
        assert!(main.hwnd().GetWindow(co::GW::CHILD).is_err());
    }

    #[test]
    fn another_thread_paints_the_child_while_main_waits() {
        thread_local! {
            static PAINTED: Cell<Option<DrawOutcome>> = const { Cell::new(None) };
        }
        gpui_platform::application().run(|cx| {
            let opened = cx.open_window(WindowOptions { show: false, focus: false, ..Default::default() }, screen);
            cx.spawn(async move |cx| {
                if let Ok(opened) = opened.await {
                    let _ = opened.update(cx, |_, window, _| {
                        let area = size(DevicePixels(480), DevicePixels(320));
                        let Place { mount, open } = open(window, area, Arc::new(|| {})).unwrap();
                        let painter = thread::spawn(move || open(area).unwrap().draw(&Scene::default()));
                        PAINTED.set(Some(painter.join().unwrap()));
                        drop(mount);
                    });
                }
                cx.update(|cx| cx.quit());
            })
            .detach();
        });
        assert_eq!(PAINTED.get(), Some(DrawOutcome::Presented));
    }
}
