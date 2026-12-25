use super::super::{Mount, Repaint};
use gpui::{DevicePixels, Pixels, Size};
use loom_linux_surface::{Surface, XCBConnection, connect_to_x11};
use raw_window_handle::XcbWindowHandle;
use std::{num::NonZeroU32, sync::Arc, thread};
use x11rb::{
    COPY_DEPTH_FROM_PARENT, COPY_FROM_PARENT,
    connection::Connection,
    errors::ReplyOrIdError,
    protocol::{
        Event,
        shape::SK,
        xfixes::{ConnectionExt as _, RegionWrapper},
        xproto::{ConfigureWindowAux, ConnectionExt as _, CreateWindowAux, EventMask, Gravity, Window, WindowClass},
    },
};

struct Child {
    connection: Arc<XCBConnection>,
    window: Window,
}

impl Mount for Child {
    fn fit(&self, size: Size<Pixels>, scale: f32) {
        let size = sides(size.to_device_pixels(scale));
        let changes = ConfigureWindowAux::new().width(u32::from(size.width)).height(u32::from(size.height));
        let _ = self.connection.configure_window(self.window, &changes);
        let _ = self.connection.flush();
    }
}

impl Drop for Child {
    fn drop(&mut self) {
        let _ = self.connection.destroy_window(self.window);
        let _ = self.connection.flush();
    }
}

fn sides(size: Size<DevicePixels>) -> Size<u16> {
    size.map(|side| side.0.clamp(1, i32::from(u16::MAX)) as u16)
}

fn cover(connection: &XCBConnection, parent: Window, size: Size<u16>) -> Result<Window, ReplyOrIdError> {
    connection.xfixes_query_version(2, 0)?.reply()?;
    let nowhere = RegionWrapper::create_region(connection, &[])?;
    let window = connection.generate_id()?;
    let looks = CreateWindowAux::new().bit_gravity(Gravity::NORTH_WEST).event_mask(EventMask::EXPOSURE | EventMask::STRUCTURE_NOTIFY);
    let class = WindowClass::INPUT_OUTPUT;
    connection.create_window(COPY_DEPTH_FROM_PARENT, window, parent, 0, 0, size.width, size.height, 0, class, COPY_FROM_PARENT, &looks)?.check()?;
    connection.xfixes_set_window_shape_region(window, SK::INPUT, 0, 0, nowhere.region())?.check()?;
    connection.map_window(window)?.check()?;
    Ok(window)
}

fn listen(connection: &XCBConnection, window: Window, repaint: &Repaint) {
    while let Ok(event) = connection.wait_for_event() {
        match event {
            Event::Expose(exposed) if exposed.count == 0 => repaint(),
            Event::DestroyNotify(gone) if gone.window == window => break,
            _ => {}
        }
    }
}

pub fn mount(parent: XcbWindowHandle, size: Size<DevicePixels>, repaint: Repaint) -> Option<(Box<dyn Mount>, Surface)> {
    let (connection, screen) = connect_to_x11()?;
    let window = cover(&connection, parent.window.get(), sides(size)).ok()?;
    let child = Child { connection: Arc::clone(&connection), window };
    let listener = Arc::clone(&connection);
    thread::Builder::new().name("loom-exposed".into()).spawn(move || listen(&listener, window, &repaint)).ok()?;
    Some((Box::new(child), Surface::X11 { connection, screen, window: NonZeroU32::new(window)?, visual: parent.visual_id }))
}

#[cfg(test)]
mod tests {
    use super::*;
    use gpui::{px, size};
    use std::{
        env,
        sync::mpsc::{RecvTimeoutError, channel},
        time::{Duration, Instant},
    };
    use x11rb::protocol::shape::ConnectionExt as _;

    const PATIENCE: Duration = Duration::from_secs(10);

    fn within(done: impl Fn() -> bool) -> bool {
        let end = Instant::now() + PATIENCE;
        while !done() && Instant::now() < end {
            thread::sleep(Duration::from_millis(5));
        }
        done()
    }

    #[test]
    #[ignore = "requires a private X11 server and GPUI_TEST_ISOLATED_DISPLAY=$DISPLAY"]
    fn a_child_covers_the_window_takes_no_input_and_goes_with_its_mount() {
        assert_eq!(env::var("GPUI_TEST_ISOLATED_DISPLAY").unwrap(), env::var("DISPLAY").unwrap());
        let (connection, screen) = connect_to_x11().unwrap();
        let root = connection.setup().roots[screen as usize].root;
        let main = connection.generate_id().unwrap();
        let looks = CreateWindowAux::new().override_redirect(1);
        let class = WindowClass::INPUT_OUTPUT;
        connection.create_window(COPY_DEPTH_FROM_PARENT, main, root, 0, 0, 480, 320, 0, class, COPY_FROM_PARENT, &looks).unwrap().check().unwrap();
        connection.map_window(main).unwrap().check().unwrap();
        let (tell, told) = channel();
        let repaint: Repaint = Arc::new(move || tell.send(()).unwrap());
        let parent = XcbWindowHandle::new(NonZeroU32::new(main).unwrap());
        let (child, surface) = mount(parent, size(DevicePixels(480), DevicePixels(320)), repaint).unwrap();
        let Surface::X11 { window, .. } = &surface else { panic!("{surface:?}") };
        let has_size = |width, height| {
            let found = connection.get_geometry(window.get()).unwrap().reply().unwrap();
            (found.width, found.height) == (width, height)
        };
        told.recv_timeout(PATIENCE).unwrap();
        let children = || connection.query_tree(main).unwrap().reply().unwrap().children;
        assert_eq!(children(), [window.get()]);
        assert!(has_size(480, 320));
        assert!(connection.shape_get_rectangles(window.get(), SK::INPUT).unwrap().reply().unwrap().rectangles.is_empty());

        child.fit(size(px(300.), px(200.)), 2.);
        assert!(within(|| has_size(600, 400)));

        drop(child);
        assert!(within(|| children().is_empty()));
        let ended = std::iter::repeat_with(|| told.recv_timeout(PATIENCE)).find_map(Result::err);
        assert_eq!(ended, Some(RecvTimeoutError::Disconnected));
    }
}
