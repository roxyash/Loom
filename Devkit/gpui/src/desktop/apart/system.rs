#[cfg(target_os = "linux")]
mod linux;

use gpui::{DevicePixels, DrawOutcome, GpuSpecs, PlatformAtlas, Scene, Size};
use std::rc::Rc;

#[cfg(target_os = "linux")]
pub use linux::open;

pub trait Easel {
    fn draw(&self, scene: &Scene) -> DrawOutcome;
    fn fit(&self, size: Size<DevicePixels>);
    fn atlas(&self) -> Rc<dyn PlatformAtlas>;
    fn specs(&self) -> Option<GpuSpecs>;
    fn draws_effects(&self) -> bool;
    fn draws_subpixels(&self) -> bool;
}

pub type Open = Box<dyn FnOnce(Size<DevicePixels>) -> gpui::Result<Rc<dyn Easel>> + Send>;

#[cfg(not(target_os = "linux"))]
pub fn open(_: &gpui::Window) -> Option<Open> {
    None
}
