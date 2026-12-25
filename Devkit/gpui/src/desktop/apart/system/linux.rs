mod wayland;
mod x11;

use super::{Easel, Open, Place, Repaint};
use gpui::{DevicePixels, DrawOutcome, GpuSpecs, PlatformAtlas, Scene, Size, Window};
use gpui_renderer_wgpu::{GpuContext, WgpuContext, WgpuRenderer, WgpuSurfaceConfig, wgpu::PresentMode};
use loom_linux_surface::Surface;
use raw_window_handle::{HasDisplayHandle, HasWindowHandle, RawWindowHandle};
use std::{
    cell::RefCell,
    io,
    rc::{Rc, Weak},
};

thread_local! {
    static GPU: RefCell<Weak<RefCell<Option<WgpuContext>>>> = const { RefCell::new(Weak::new()) };
}

fn shared_gpu() -> GpuContext {
    GPU.with_borrow_mut(|shared| {
        shared.upgrade().unwrap_or_else(|| {
            let gpu = GpuContext::default();
            *shared = Rc::downgrade(&gpu);
            gpu
        })
    })
}

struct Canvas {
    renderer: RefCell<WgpuRenderer>,
    surface: Surface,
}

impl Easel for Canvas {
    fn draw(&self, scene: &Scene) -> DrawOutcome {
        let mut renderer = self.renderer.borrow_mut();
        if renderer.device_lost() {
            if let Err(e) = renderer.recover(&self.surface) {
                eprintln!("Loom render thread: {e:#}");
            }
            return DrawOutcome::Deferred;
        }
        let is_shown = renderer.draw(scene);
        if renderer.needs_redraw() || !is_shown { DrawOutcome::Deferred } else { DrawOutcome::Presented }
    }

    fn fit(&self, size: Size<DevicePixels>) {
        self.renderer.borrow_mut().update_drawable_size(size);
    }

    fn atlas(&self) -> Rc<dyn PlatformAtlas> {
        self.renderer.borrow().sprite_atlas().clone()
    }

    fn specs(&self) -> Option<GpuSpecs> {
        self.renderer.borrow().gpu_specs()
    }

    fn draws_effects(&self) -> bool {
        self.renderer.borrow().supports_backdrop_effects()
    }

    fn draws_subpixels(&self) -> bool {
        self.renderer.borrow().supports_dual_source_blending()
    }
}

fn offers_mailbox(gpu: &GpuContext, surface: &Surface) -> bool {
    gpu.borrow().as_ref().is_some_and(|gpu| {
        let surface = gpu.instance.create_surface(surface.clone());
        surface.is_ok_and(|surface| surface.get_capabilities(&gpu.adapter).present_modes.contains(&PresentMode::Mailbox))
    })
}

pub fn open(window: &Window, size: Size<DevicePixels>, repaint: Repaint) -> Option<Place> {
    let handle = HasWindowHandle::window_handle(window).ok()?;
    let (mount, surface) = match handle.as_raw() {
        RawWindowHandle::Wayland(_) => wayland::mount(HasDisplayHandle::display_handle(window).ok()?, handle)?,
        RawWindowHandle::Xcb(handle) => x11::mount(handle, size, repaint)?,
        _ => return None,
    };
    let open: Open = Box::new(move |size| {
        let is_wayland = matches!(surface, Surface::Wayland { .. });
        let preferred_present_mode = is_wayland.then_some(PresentMode::Mailbox);
        let config = WgpuSurfaceConfig { size, transparent: false, preferred_present_mode };
        let gpu = shared_gpu();
        let renderer = WgpuRenderer::new(Rc::clone(&gpu), &surface, config, None)?;
        if is_wayland && !offers_mailbox(&gpu, &surface) {
            return Err(io::Error::other("without a mailbox a hidden window would stop the others").into());
        }
        Ok(Rc::new(Canvas { renderer: RefCell::new(renderer), surface }))
    });
    Some(Place { mount, open })
}
