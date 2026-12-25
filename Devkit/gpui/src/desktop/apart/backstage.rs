use super::{host::Pane, room::Stand};
use futures::channel::oneshot;
use gpui::*;
use std::{
    cell::Cell,
    collections::VecDeque,
    env,
    ffi::OsString,
    io, mem,
    path::{Path, PathBuf},
    rc::Rc,
    sync::{Arc, Mutex, MutexGuard, PoisonError},
    thread::{self, ThreadId},
    time::{Duration, Instant},
};
#[cfg(target_os = "windows")]
use smallvec::SmallVec;

const LONGEST_REST: Duration = Duration::from_secs(3600);

fn lock<T>(mutex: &Mutex<T>) -> MutexGuard<'_, T> {
    mutex.lock().unwrap_or_else(PoisonError::into_inner)
}

pub struct Turns {
    owner: ThreadId,
    ready: Mutex<VecDeque<RunnableVariant>>,
    later: Mutex<Vec<(Instant, RunnableVariant)>>,
}

impl Turns {
    fn new() -> Arc<Self> {
        Arc::new(Self { owner: thread::current().id(), ready: Mutex::default(), later: Mutex::default() })
    }

    fn next(&self) -> Option<RunnableVariant> {
        lock(&self.ready).pop_front()
    }

    pub fn run(&self) {
        let now = Instant::now();
        let due: Vec<_> = lock(&self.later).extract_if(.., |(due, _)| *due <= now).map(|(_, task)| task).collect();
        lock(&self.ready).extend(due);
        while let Some(task) = self.next() {
            task.run();
        }
    }

    pub fn clear(&self) {
        let later = mem::take(&mut *lock(&self.later));
        drop(later);
        while self.next().is_some() {}
    }

    pub fn rest(&self) -> Duration {
        let due = lock(&self.later).iter().map(|(due, _)| *due).min();
        due.map_or(LONGEST_REST, |due| due.saturating_duration_since(Instant::now()))
    }
}

impl PlatformDispatcher for Turns {
    fn is_main_thread(&self) -> bool {
        thread::current().id() == self.owner
    }

    fn dispatch(&self, task: RunnableVariant, _: Priority) {
        lock(&self.ready).push_back(task);
    }

    fn dispatch_on_main_thread(&self, task: RunnableVariant, _: Priority) {
        lock(&self.ready).push_back(task);
    }

    fn dispatch_after(&self, wait: Duration, task: RunnableVariant) {
        lock(&self.later).push((Instant::now() + wait, task));
    }

    fn spawn_dedicated_thread(&self, name: String, _: ThreadPriority, body: Box<dyn FnOnce() + Send>) -> Result<()> {
        thread::Builder::new().name(name).spawn(body)?;
        Ok(())
    }
}

struct Keys;

impl PlatformKeyboardLayout for Keys {
    fn id(&self) -> &str {
        "loom-render"
    }

    fn name(&self) -> &str {
        "loom-render"
    }
}

pub struct Backstage {
    executor: ForegroundExecutor,
    windows: HeadlessWindows,
    fonts: Arc<dyn PlatformTextSystem>,
    next: Rc<Cell<Option<Rc<Stand>>>>,
}

impl Backstage {
    pub fn new(next: Rc<Cell<Option<Rc<Stand>>>>, fonts: Arc<dyn PlatformTextSystem>) -> (Self, Arc<Turns>) {
        let turns = Turns::new();
        let executor = ForegroundExecutor::new(turns.clone());
        (Self { windows: HeadlessWindows::new(executor.clone()), executor, fonts, next }, turns)
    }
}

fn nothing<T: 'static>() -> Task<Result<T>> {
    Task::ready(Err(io::Error::from(io::ErrorKind::Unsupported).into()))
}

#[rustfmt::skip]
impl Platform for Backstage {
    fn open_window(&self, _: AnyWindowHandle, params: WindowParams) -> Result<Box<dyn PlatformWindow>> {
        let stand = self.next.take().ok_or(io::ErrorKind::NotFound).map_err(io::Error::from)?;
        Ok(Box::new(Pane::behind(self.windows.open(params, WindowAppearance::Light), stand)))
    }
    fn platform_info(&self) -> PlatformInfo { PlatformInfo { os: OperatingSystem::Unknown, target: PlatformTarget::Native } }
    fn foreground_executor(&self) -> ForegroundExecutor { self.executor.clone() }
    fn text_system(&self) -> Arc<dyn PlatformTextSystem> { self.fonts.clone() }
    fn run(&self, launched: Box<dyn 'static + FnOnce()>) { launched() }
    fn quit(&self) {}
    fn restart(&self, _: Option<PathBuf>, _: Vec<OsString>) {}
    fn activate(&self, _: bool) {}
    fn displays(&self) -> Vec<Rc<dyn PlatformDisplay>> { vec![] }
    fn primary_display(&self) -> Option<Rc<dyn PlatformDisplay>> { None }
    fn on_displays_changed(&self, _: Box<dyn FnMut()>) {}
    fn active_window(&self) -> Option<AnyWindowHandle> { None }
    fn window_appearance(&self) -> WindowAppearance { WindowAppearance::Light }
    fn open_url(&self, _: &str) {}
    fn on_open_urls(&self, _: Box<dyn FnMut(Vec<String>)>) {}
    fn register_url_scheme(&self, _: &str) -> Task<Result<()>> { nothing() }
    fn prompt_for_paths(&self, _: PathPromptOptions) -> oneshot::Receiver<Result<Option<Vec<PathBuf>>>> { oneshot::channel().1 }
    fn prompt_for_new_path(&self, _: &Path, _: Option<&str>) -> oneshot::Receiver<Result<Option<PathBuf>>> { oneshot::channel().1 }
    fn reveal_path(&self, _: &Path) {}
    fn open_with_system(&self, _: &Path) {}
    fn on_quit(&self, _: Box<dyn FnMut() -> bool>) {}
    fn on_reopen(&self, _: Box<dyn FnMut()>) {}
    fn prevent_app_nap(&self, _: &str) -> ActivityGuard { ActivityGuard::new(|| {}) }
    fn prevent_idle_sleep(&self, _: &str) -> Task<Result<ActivityGuard>> { nothing() }
    fn app_path(&self) -> Result<PathBuf> { Ok(env::current_exe()?) }
    fn path_for_auxiliary_executable(&self, _: &str) -> Result<PathBuf> { Ok(env::current_exe()?) }
    fn set_cursor_style(&self, _: CursorStyle) {}
    fn hide_cursor_until_mouse_moves(&self) {}
    fn is_cursor_visible(&self) -> bool { true }
    fn should_auto_hide_scrollbars(&self) -> bool { false }
    fn read_clipboard(&self, _: ClipboardKind) -> Option<ClipboardItem> { None }
    fn write_clipboard(&self, _: ClipboardKind, _: ClipboardItem) {}
    fn write_credentials(&self, _: &str, _: &str, _: &[u8]) -> Task<Result<()>> { nothing() }
    fn read_credentials(&self, _: &str) -> Task<Result<Option<(String, Vec<u8>)>>> { nothing() }
    fn delete_credentials(&self, _: &str) -> Task<Result<()>> { nothing() }
    fn keyboard_layout(&self) -> Box<dyn PlatformKeyboardLayout> { Box::new(Keys) }
    fn on_keyboard_layout_change(&self, _: Box<dyn FnMut()>) {}
    #[cfg(target_os = "macos")]
    fn set_activation_policy(&self, _: ActivationPolicy) {}
    #[cfg(target_os = "macos")]
    fn hide(&self) {}
    #[cfg(target_os = "macos")]
    fn hide_other_apps(&self) {}
    #[cfg(target_os = "macos")]
    fn unhide_other_apps(&self) {}
    #[cfg(target_os = "windows")]
    fn perform_dock_menu_action(&self, _: usize) {}
    #[cfg(target_os = "windows")]
    fn update_jump_list(&self, _: Vec<MenuItem>, _: Vec<SmallVec<[PathBuf; 2]>>) -> Task<Vec<SmallVec<[PathBuf; 2]>>> { Task::ready(vec![]) }
}
