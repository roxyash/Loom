#[cfg(target_os = "linux")]
mod linux;
#[cfg(target_os = "windows")]
mod windows;

use gpui::{DevicePixels, DrawOutcome, GpuSpecs, Pixels, PlatformAtlas, Scene, Size};
use std::{rc::Rc, sync::Arc};

#[cfg(target_os = "linux")]
pub use linux::open;
#[cfg(target_os = "windows")]
pub use self::windows::open;

pub const HAS_STEP: bool = cfg!(any(target_os = "linux", target_os = "windows"));

pub trait Easel {
    fn draw(&self, scene: &Scene) -> DrawOutcome;
    fn fit(&self, size: Size<DevicePixels>);
    fn atlas(&self) -> Rc<dyn PlatformAtlas>;
    fn specs(&self) -> Option<GpuSpecs>;
    fn draws_effects(&self) -> bool;
    fn draws_subpixels(&self) -> bool;
}

pub trait Mount {
    fn fit(&self, _: Size<Pixels>, _: f32) {}
    fn needs_main(&self) -> bool {
        false
    }
    fn main_presented(&self) {}
    fn abandon(self: Box<Self>) {}
}

pub type Open = Box<dyn FnOnce(Size<DevicePixels>) -> gpui::Result<Rc<dyn Easel>> + Send>;
pub type Repaint = Arc<dyn Fn() + Send + Sync>;

pub struct Place {
    pub mount: Box<dyn Mount>,
    pub open: Open,
}

#[cfg(not(any(target_os = "linux", target_os = "windows")))]
pub fn open(_: &gpui::Window, _: Size<DevicePixels>, _: Repaint) -> Option<Place> {
    None
}
