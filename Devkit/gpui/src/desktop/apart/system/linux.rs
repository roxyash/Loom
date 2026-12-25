use super::{Easel, Open};
use gpui::{DevicePixels, DrawOutcome, GpuSpecs, PlatformAtlas, Scene, Size, Window};
use gpui_renderer_wgpu::{GpuContext, WgpuRenderer, WgpuSurfaceConfig};
use loom_x11_surface::Surface;
use raw_window_handle::{HasWindowHandle, RawWindowHandle};
use std::{cell::RefCell, rc::Rc};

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

pub fn open(window: &Window) -> Option<Open> {
    if window.gpu_specs()?.driver_name != "gpui_renderer_cpu" {
        return None;
    }
    let RawWindowHandle::Xcb(handle) = HasWindowHandle::window_handle(window).ok()?.as_raw() else { return None };
    let surface = Surface::open(handle.window, handle.visual_id)?;
    Some(Box::new(move |size| {
        let config = WgpuSurfaceConfig { size, transparent: false, preferred_present_mode: None };
        let renderer = WgpuRenderer::new(GpuContext::default(), &surface, config, None)?;
        Ok(Rc::new(Canvas { renderer: RefCell::new(renderer), surface }))
    }))
}
