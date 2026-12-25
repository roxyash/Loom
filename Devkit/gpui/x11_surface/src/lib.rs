use raw_window_handle::{DisplayHandle, HandleError, HasDisplayHandle, HasWindowHandle, WindowHandle, XcbDisplayHandle, XcbWindowHandle};
use std::num::NonZeroU32;
use std::ptr::NonNull;
use std::sync::Arc;
use x11rb::xcb_ffi::XCBConnection;

#[derive(Clone)]
pub struct Surface {
    connection: Arc<XCBConnection>,
    screen: i32,
    window: NonZeroU32,
    visual: Option<NonZeroU32>,
}

impl std::fmt::Debug for Surface {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "Surface({})", self.window)
    }
}

impl Surface {
    pub fn open(window: NonZeroU32, visual: Option<NonZeroU32>) -> Option<Self> {
        let (connection, screen) = XCBConnection::connect(None).ok()?;
        Some(Self { connection: Arc::new(connection), screen: screen as i32, window, visual })
    }
}

impl HasWindowHandle for Surface {
    fn window_handle(&self) -> Result<WindowHandle<'_>, HandleError> {
        let mut handle = XcbWindowHandle::new(self.window);
        handle.visual_id = self.visual;
        Ok(unsafe { WindowHandle::borrow_raw(handle.into()) })
    }
}

impl HasDisplayHandle for Surface {
    fn display_handle(&self) -> Result<DisplayHandle<'_>, HandleError> {
        let handle = XcbDisplayHandle::new(NonNull::new(self.connection.get_raw_xcb_connection()), self.screen);
        Ok(unsafe { DisplayHandle::borrow_raw(handle.into()) })
    }
}
