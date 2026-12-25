use super::super::Mount;
use gpui::{Pixels, Size};
use loom_linux_surface::Surface;
use raw_window_handle::{DisplayHandle, WindowHandle};
use std::{
    cell::{Cell, RefCell},
    mem,
    rc::{Rc, Weak},
};
use wayland_client::{
    Connection, Dispatch, EventQueue, Proxy, QueueHandle, delegate_noop,
    globals::{GlobalListContents, registry_queue_init},
    protocol::{
        wl_compositor::WlCompositor,
        wl_region::WlRegion,
        wl_registry::{self, WlRegistry},
        wl_subcompositor::WlSubcompositor,
        wl_subsurface::WlSubsurface,
        wl_surface::{self, WlSurface},
    },
};
use wayland_protocols::wp::viewporter::client::{wp_viewport::WpViewport, wp_viewporter::WpViewporter};

struct Events;

impl Dispatch<WlRegistry, GlobalListContents> for Events {
    fn event(_: &mut Self, _: &WlRegistry, _: wl_registry::Event, _: &GlobalListContents, _: &Connection, _: &QueueHandle<Self>) {}
}

delegate_noop!(Events: WlCompositor);
delegate_noop!(Events: WlRegion);
delegate_noop!(Events: WlSubcompositor);
delegate_noop!(Events: WlSubsurface);
delegate_noop!(Events: ignore WlSurface);
delegate_noop!(Events: WpViewport);
delegate_noop!(Events: WpViewporter);

struct Shell {
    connection: Connection,
    queue: RefCell<EventQueue<Events>>,
    compositor: WlCompositor,
    subcompositor: WlSubcompositor,
    viewporter: Option<WpViewporter>,
}

thread_local! {
    static SHELL: RefCell<Weak<Shell>> = const { RefCell::new(Weak::new()) };
}

impl Shell {
    fn new(connection: Connection) -> Option<Self> {
        let (globals, queue) = registry_queue_init::<Events>(&connection).ok()?;
        let handle = queue.handle();
        Some(Self {
            compositor: globals.bind(&handle, wl_surface::REQ_SET_BUFFER_SCALE_SINCE..=wl_surface::REQ_DAMAGE_BUFFER_SINCE, ()).ok()?,
            subcompositor: globals.bind(&handle, 1..=1, ()).ok()?,
            viewporter: globals.bind(&handle, 1..=1, ()).ok(),
            queue: RefCell::new(queue),
            connection,
        })
    }

    fn shared(display: DisplayHandle<'_>) -> Option<Rc<Self>> {
        SHELL.with_borrow_mut(|shared| {
            shared.upgrade().or_else(|| {
                let shell = Rc::new(Self::new(loom_wayland_window::connection(display)?)?);
                *shared = Rc::downgrade(&shell);
                Some(shell)
            })
        })
    }

    fn cover(self: Rc<Self>, parent: &WlSurface) -> Child {
        let mut queue = self.queue.borrow_mut();
        let _ = queue.dispatch_pending(&mut Events);
        let handle = queue.handle();
        drop(queue);
        let surface = self.compositor.create_surface(&handle, ());
        let nowhere = self.compositor.create_region(&handle, ());
        surface.set_input_region(Some(&nowhere));
        nowhere.destroy();
        let place = self.subcompositor.get_subsurface(&surface, parent, &handle, ());
        let viewport = self.viewporter.as_ref().map(|viewporter| viewporter.get_viewport(&surface, &handle, ()));
        Child { shell: self, surface, place, viewport, is_held: Cell::new(true) }
    }
}

struct Child {
    shell: Rc<Shell>,
    surface: WlSurface,
    place: WlSubsurface,
    viewport: Option<WpViewport>,
    is_held: Cell<bool>,
}

impl Mount for Child {
    fn fit(&self, size: Size<Pixels>, scale: f32) {
        self.place.set_sync();
        self.is_held.set(true);
        match &self.viewport {
            Some(viewport) => {
                let size = size.map(|length| (f32::from(length) as i32).max(1));
                viewport.set_destination(size.width, size.height);
            }
            None => self.surface.set_buffer_scale(scale.round().max(1.) as i32),
        }
    }

    fn needs_main(&self) -> bool {
        true
    }

    fn main_presented(&self) {
        if self.is_held.take() {
            self.place.set_desync();
        }
    }

    fn abandon(self: Box<Self>) {
        self.place.destroy();
        mem::forget(self);
    }
}

impl Drop for Child {
    fn drop(&mut self) {
        if let Some(viewport) = &self.viewport {
            viewport.destroy();
        }
        self.place.destroy();
        self.surface.destroy();
    }
}

pub fn mount(display: DisplayHandle<'_>, window: WindowHandle<'_>) -> Option<(Box<dyn Mount>, Surface)> {
    let shell = Shell::shared(display)?;
    let parent = loom_wayland_window::surface(&shell.connection, window)?;
    let child = shell.cover(&parent);
    let surface = Surface::Wayland { connection: child.shell.connection.clone(), surface: child.surface.clone() };
    Some((Box::new(child), surface))
}

#[cfg(test)]
mod tests {
    use super::*;
    use gpui::{px, size};
    use std::{
        io::{Read, Write},
        os::unix::net::UnixStream,
        sync::mpsc::{Sender, channel},
        thread,
    };
    use wayland_client::protocol::{wl_callback, wl_display, wl_subcompositor, wl_subsurface};
    use wayland_protocols::wp::viewporter::client::wp_viewport;

    const DISPLAY: u32 = 1;
    const GLOBALS: [(&str, u32); 3] = [("wl_compositor", 6), ("wl_subcompositor", 1), ("wp_viewporter", 1)];

    type Request = (u32, u16, Vec<u32>);

    fn word(bytes: &[u8]) -> u32 {
        u32::from_ne_bytes(bytes.try_into().unwrap())
    }

    fn text(text: &str) -> Vec<u32> {
        let mut bytes = text.as_bytes().to_vec();
        bytes.resize((text.len() + 1).next_multiple_of(4), 0);
        std::iter::once(text.len() as u32 + 1).chain(bytes.chunks_exact(4).map(word)).collect()
    }

    fn emit(mut socket: &UnixStream, object: u32, opcode: u16, arguments: &[u32]) {
        let size = 8 + 4 * arguments.len() as u32;
        let words = [object, size << 16 | u32::from(opcode)];
        let message: Vec<u8> = words.iter().chain(arguments).flat_map(|word| word.to_ne_bytes()).collect();
        socket.write_all(&message).unwrap();
    }

    fn serve(mut socket: UnixStream, requests: &Sender<Request>) -> Option<()> {
        loop {
            let mut header = [0; 8];
            socket.read_exact(&mut header).ok()?;
            let (object, size, opcode) = (word(&header[..4]), word(&header[4..]) >> 16, word(&header[4..]) as u16);
            let mut body = vec![0; size as usize - 8];
            socket.read_exact(&mut body).ok()?;
            let arguments: Vec<u32> = body.chunks_exact(4).map(word).collect();
            let last = arguments.last().copied().unwrap_or_default();
            if object != DISPLAY {
                requests.send((object, opcode, arguments)).ok()?;
            } else if opcode == wl_display::REQ_SYNC_OPCODE {
                emit(&socket, last, wl_callback::EVT_DONE_OPCODE, &[0]);
            } else {
                for (name, (interface, version)) in (1..).zip(GLOBALS) {
                    emit(&socket, last, wl_registry::EVT_GLOBAL_OPCODE, &[&[name], text(interface).as_slice(), &[version]].concat());
                }
            }
        }
    }

    #[test]
    fn a_new_size_is_shown_with_the_next_picture_of_main() {
        let (client, socket) = UnixStream::pair().unwrap();
        let (send, requests) = channel();
        thread::spawn(move || serve(socket, &send));
        let connection = Connection::from_socket(client).unwrap();
        let seen = || {
            connection.roundtrip().unwrap();
            requests.try_iter().collect::<Vec<Request>>()
        };
        let shell = Rc::new(Shell::new(connection.clone()).unwrap());
        let parent = shell.compositor.create_surface(&shell.queue.borrow().handle(), ());
        let child = Rc::clone(&shell).cover(&parent);
        let surface = child.surface.clone();
        let viewport = child.viewport.as_ref().unwrap().id().protocol_id();
        let [above, main, place, factory] = [surface.id(), parent.id(), child.place.id(), shell.subcompositor.id()].map(|id| id.protocol_id());
        assert!(seen().contains(&(factory, wl_subcompositor::REQ_GET_SUBSURFACE_OPCODE, vec![place, above, main])));

        child.fit(size(px(480.), px(320.)), 1.25);
        surface.commit();
        parent.commit();
        child.main_presented();
        surface.commit();
        parent.commit();
        child.main_presented();
        let shows = |surface| (surface, wl_surface::REQ_COMMIT_OPCODE, vec![]);
        let expected: [Request; 7] = [
            (place, wl_subsurface::REQ_SET_SYNC_OPCODE, vec![]),
            (viewport, wp_viewport::REQ_SET_DESTINATION_OPCODE, vec![480, 320]),
            shows(above),
            shows(main),
            (place, wl_subsurface::REQ_SET_DESYNC_OPCODE, vec![]),
            shows(above),
            shows(main),
        ];
        assert_eq!(seen(), expected);

        drop(child);
        let expected: [Request; 3] = [
            (viewport, wp_viewport::REQ_DESTROY_OPCODE, vec![]),
            (place, wl_subsurface::REQ_DESTROY_OPCODE, vec![]),
            (above, wl_surface::REQ_DESTROY_OPCODE, vec![]),
        ];
        assert_eq!(seen(), expected);
    }
}
