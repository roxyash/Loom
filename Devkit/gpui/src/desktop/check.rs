use super::stage;
use gpui::{ContentMask, Pixels, PlatformWindow, Scene, Window};

pub fn ticked(_: bool) {}
pub fn painted(_: Vec<u64>) {}
pub fn mark(_: &mut Window, _: usize, _: gpui::Bounds<Pixels>) { let _: Option<ContentMask<Pixels>> = None; }
pub fn numbers(_: &stage::Scene) {}
pub fn shown(_: &Scene, _: &dyn PlatformWindow) {}
