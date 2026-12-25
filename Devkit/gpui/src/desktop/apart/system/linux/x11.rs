use super::super::Mount;
use gpui::Window;
use loom_linux_surface::{Surface, connect_to_x11};
use raw_window_handle::XcbWindowHandle;

struct Same;

impl Mount for Same {}

pub fn mount(parent: XcbWindowHandle, window: &Window) -> Option<(Box<dyn Mount>, Surface)> {
    if window.gpu_specs()?.driver_name != "gpui_renderer_cpu" {
        return None;
    }
    let (connection, screen) = connect_to_x11()?;
    Some((Box::new(Same), Surface::X11 { connection, screen, window: parent.window, visual: parent.visual_id }))
}
