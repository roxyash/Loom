#![cfg(target_os = "linux")]
use raw_window_handle::{
    DisplayHandle, HandleError, HasDisplayHandle, HasWindowHandle, RawDisplayHandle, RawWindowHandle, WaylandDisplayHandle, WaylandWindowHandle,
    WindowHandle, XcbDisplayHandle, XcbWindowHandle,
};
use std::{ffi::c_void, num::NonZeroU32, ptr::NonNull, sync::Arc};
use wayland_client::{Connection, Proxy, protocol::wl_surface::WlSurface};
pub use x11rb::xcb_ffi::XCBConnection;

#[derive(Clone, Debug)]
pub enum Surface {
    Wayland { connection: Connection, surface: WlSurface },
    X11 { connection: Arc<XCBConnection>, screen: i32, window: NonZeroU32, visual: Option<NonZeroU32> },
}

pub fn connect_to_x11() -> Option<(Arc<XCBConnection>, i32)> {
    let (connection, screen) = XCBConnection::connect(None).ok()?;
    Some((Arc::new(connection), screen as i32))
}

fn pointer<T>(raw: *mut T) -> Result<NonNull<c_void>, HandleError> {
    NonNull::new(raw.cast()).ok_or(HandleError::Unavailable)
}

impl HasWindowHandle for Surface {
    fn window_handle(&self) -> Result<WindowHandle<'_>, HandleError> {
        let raw: RawWindowHandle = match self {
            Self::Wayland { surface, .. } => WaylandWindowHandle::new(pointer(surface.id().as_ptr())?).into(),
            Self::X11 { window, visual, .. } => {
                let mut handle = XcbWindowHandle::new(*window);
                handle.visual_id = *visual;
                handle.into()
            }
        };
        Ok(unsafe { WindowHandle::borrow_raw(raw) })
    }
}

impl HasDisplayHandle for Surface {
    fn display_handle(&self) -> Result<DisplayHandle<'_>, HandleError> {
        let raw: RawDisplayHandle = match self {
            Self::Wayland { connection, .. } => WaylandDisplayHandle::new(pointer(connection.backend().display_ptr())?).into(),
            Self::X11 { connection, screen, .. } => XcbDisplayHandle::new(NonNull::new(connection.get_raw_xcb_connection()), *screen).into(),
        };
        Ok(unsafe { DisplayHandle::borrow_raw(raw) })
    }
}
