use super::flight;
use futures::channel::oneshot;
use gpui::*;
use raw_window_handle::{DisplayHandle, HandleError, HasDisplayHandle, HasWindowHandle, WindowHandle as Handle};
use std::ffi::OsString;
use std::path::{Path, PathBuf};
use std::rc::Rc;
use std::sync::Arc;

pub struct Host(pub Rc<dyn Platform>);

struct Pane(Box<dyn PlatformWindow>);

impl Drop for Pane {
    fn drop(&mut self) { super::apart::stop() }
}

impl HasWindowHandle for Pane {
    fn window_handle(&self) -> std::result::Result<Handle<'_>, HandleError> { self.0.window_handle() }
}

impl HasDisplayHandle for Pane {
    fn display_handle(&self) -> std::result::Result<DisplayHandle<'_>, HandleError> { self.0.display_handle() }
}

#[rustfmt::skip]
impl Platform for Host {
    fn open_window(&self, handle: AnyWindowHandle, options: WindowParams) -> gpui::Result<Box<dyn PlatformWindow>> {
        Ok(Box::new(Pane(self.0.open_window(handle, options)?)))
    }
    fn platform_info(&self) -> PlatformInfo { self.0.platform_info() }
    fn foreground_executor(&self) -> ForegroundExecutor { self.0.foreground_executor() }
    fn text_system(&self) -> Arc<dyn PlatformTextSystem> { self.0.text_system() }
    fn run(&self, on_finish_launching: Box<dyn 'static + FnOnce()>) { self.0.run(on_finish_launching) }
    fn quit(&self) { self.0.quit() }
    fn set_initial_windowing(&self, _request: WindowingRequest) { self.0.set_initial_windowing(_request) }
    fn request_windowing(&self, _request: WindowingRequest) -> Task<gpui::Result<()>> { self.0.request_windowing(_request) }
    fn restart(&self, binary_path: Option<PathBuf>, arguments: Vec<OsString>) { self.0.restart(binary_path, arguments) }
    fn activate(&self, ignoring_other_apps: bool) { self.0.activate(ignoring_other_apps) }
    fn displays(&self) -> Vec<Rc<dyn PlatformDisplay>> { self.0.displays() }
    fn primary_display(&self) -> Option<Rc<dyn PlatformDisplay>> { self.0.primary_display() }
    fn on_displays_changed(&self, callback: Box<dyn FnMut()>) { self.0.on_displays_changed(callback) }
    fn active_window(&self) -> Option<AnyWindowHandle> { self.0.active_window() }
    fn window_stack(&self) -> Option<Vec<AnyWindowHandle>> { self.0.window_stack() }
    fn window_appearance(&self) -> WindowAppearance { self.0.window_appearance() }
    fn set_window_appearance(&self, _appearance: Option<WindowAppearance>) { self.0.set_window_appearance(_appearance) }
    fn button_layout(&self) -> Option<WindowButtonLayout> { self.0.button_layout() }
    fn text_scale_factor(&self) -> f32 { self.0.text_scale_factor() }
    fn on_text_scale_factor_change(&self, _callback: Box<dyn FnMut()>) { self.0.on_text_scale_factor_change(_callback) }
    fn open_url(&self, url: &str) { self.0.open_url(url) }
    fn on_open_urls(&self, callback: Box<dyn FnMut(Vec<String>)>) { self.0.on_open_urls(callback) }
    fn register_url_scheme(&self, url: &str) -> Task<gpui::Result<()>> { self.0.register_url_scheme(url) }
    fn prompt_for_paths( &self, options: PathPromptOptions, ) -> oneshot::Receiver<gpui::Result<Option<Vec<PathBuf>>>> { self.0.prompt_for_paths(options) }
    fn prompt_for_new_path( &self, directory: &Path, suggested_name: Option<&str>, ) -> oneshot::Receiver<gpui::Result<Option<PathBuf>>> { self.0.prompt_for_new_path(directory, suggested_name) }
    fn can_select_mixed_files_and_dirs(&self) -> bool { self.0.can_select_mixed_files_and_dirs() }
    fn reveal_path(&self, path: &Path) { self.0.reveal_path(path) }
    fn open_with_system(&self, path: &Path) { self.0.open_with_system(path) }
    fn add_recent_document(&self, _path: &Path) { self.0.add_recent_document(_path) }
    fn on_quit(&self, callback: Box<dyn FnMut() -> bool>) { self.0.on_quit(callback) }
    fn on_reopen(&self, callback: Box<dyn FnMut()>) { self.0.on_reopen(callback) }
    fn on_system_sleep(&self, _callback: Box<dyn FnMut()>) { self.0.on_system_sleep(_callback) }
    fn on_system_wake(&self, _callback: Box<dyn FnMut()>) { self.0.on_system_wake(_callback) }
    fn on_app_lifecycle(&self, _callback: Box<dyn FnMut(AppLifecyclePhase)>) { self.0.on_app_lifecycle(_callback) }
    fn on_memory_warning(&self, _callback: Box<dyn FnMut()>) { self.0.on_memory_warning(_callback) }
    fn install_menus(&self, _menus: &[Menu], _keymap: &Keymap) { self.0.install_menus(_menus, _keymap) }
    fn set_dock_menu(&self, _menu: Vec<MenuItem>, _keymap: &Keymap) { self.0.set_dock_menu(_menu, _keymap) }
    fn on_app_menu_action(&self, _callback: Box<dyn FnMut(&dyn Action)>) { self.0.on_app_menu_action(_callback) }
    fn on_will_open_app_menu(&self, _callback: Box<dyn FnMut()>) { self.0.on_will_open_app_menu(_callback) }
    fn on_validate_app_menu_command( &self, _callback: Box<dyn FnMut(&dyn Action) -> Option<MenuCommandState>>, ) { self.0.on_validate_app_menu_command(_callback) }
    fn thermal_state(&self) -> ThermalState { self.0.thermal_state() }
    fn on_thermal_state_change(&self, _callback: Box<dyn FnMut()>) { self.0.on_thermal_state_change(_callback) }
    fn prevent_app_nap(&self, reason: &str) -> ActivityGuard { self.0.prevent_app_nap(reason) }
    fn prevent_idle_sleep(&self, reason: &str) -> Task<gpui::Result<ActivityGuard>> { self.0.prevent_idle_sleep(reason) }
    fn power_mode(&self) -> PowerMode { self.0.power_mode() }
    fn on_power_mode_change(&self, _callback: Box<dyn FnMut()>) { self.0.on_power_mode_change(_callback) }
    fn set_app_identity(&self, identifier: &str, name: &str) { self.0.set_app_identity(identifier, name) }
    fn show_system_notification(&self, notification: SystemNotification) { self.0.show_system_notification(notification) }
    fn dismiss_system_notification(&self, tag: &str) -> Task<()> { self.0.dismiss_system_notification(tag) }
    fn on_system_notification_response( &self, callback: Box<dyn FnMut(SystemNotificationResponse)>, ) { self.0.on_system_notification_response(callback) }
    fn compositor_name(&self) -> &'static str { self.0.compositor_name() }
    fn graphical_environment(&self) -> Option<GraphicalEnvironment> { self.0.graphical_environment() }
    fn app_path(&self) -> gpui::Result<PathBuf> { self.0.app_path() }
    fn path_for_auxiliary_executable(&self, name: &str) -> gpui::Result<PathBuf> { self.0.path_for_auxiliary_executable(name) }
    fn set_cursor_style(&self, style: CursorStyle) { self.0.set_cursor_style(style) }
    fn hide_cursor_until_mouse_moves(&self) { self.0.hide_cursor_until_mouse_moves() }
    fn is_cursor_visible(&self) -> bool { self.0.is_cursor_visible() }
    fn should_auto_hide_scrollbars(&self) -> bool { self.0.should_auto_hide_scrollbars() }
    fn read_clipboard(&self, kind: ClipboardKind) -> Option<ClipboardItem> { self.0.read_clipboard(kind) }
    fn write_clipboard(&self, kind: ClipboardKind, item: ClipboardItem) { self.0.write_clipboard(kind, item) }
    fn set_clipboard_image_preferences(&self, _preferences: gpui::ClipboardImagePreferences) { self.0.set_clipboard_image_preferences(_preferences) }
    fn read_clipboard_async( &self, kind: ClipboardKind, ) -> Task<Result<Option<ClipboardItem>, ClipboardReadError>> { self.0.read_clipboard_async(kind) }
    fn write_credentials(&self, key: &str, username: &str, password: &[u8]) -> Task<gpui::Result<()>> { self.0.write_credentials(key, username, password) }
    fn write_credentials_if_not_exists( &self, _key: &str, _username: &str, _password: &[u8], ) -> Task<gpui::Result<bool>> { self.0.write_credentials_if_not_exists(_key, _username, _password) }
    fn read_credentials(&self, key: &str) -> Task<gpui::Result<Option<(String, Vec<u8>)>>> { self.0.read_credentials(key) }
    fn delete_credentials(&self, key: &str) -> Task<gpui::Result<()>> { self.0.delete_credentials(key) }
    fn keyboard_layout(&self) -> Box<dyn PlatformKeyboardLayout> { self.0.keyboard_layout() }
    fn on_keyboard_layout_change(&self, callback: Box<dyn FnMut()>) { self.0.on_keyboard_layout_change(callback) }
    fn gestures(&self) -> Option<Rc<dyn PlatformGestures>> { self.0.gestures() }
}

#[rustfmt::skip]
impl PlatformWindow for Pane {
    fn on_request_frame(&self, mut callback: Box<dyn FnMut(RequestFrameOptions)>) {
        self.0.on_request_frame(Box::new(move |mut options| {
            options.require_presentation = flight::awaits(options.require_presentation);
            callback(options);
        }));
    }
    fn draw(&self, scene: &Scene) -> DrawOutcome { flight::shown(scene, true, &*self.0) }
    fn draw_if_changed(&self, scene: &Scene) -> DrawOutcome { flight::shown(scene, false, &*self.0) }
    fn bounds(&self) -> Bounds<Pixels> { self.0.bounds() }
    fn is_maximized(&self) -> bool { self.0.is_maximized() }
    fn window_bounds(&self) -> WindowBounds { self.0.window_bounds() }
    fn inner_window_bounds(&self) -> WindowBounds { self.0.inner_window_bounds() }
    fn content_size(&self) -> Size<Pixels> { self.0.content_size() }
    fn resize(&mut self, size: Size<Pixels>) { self.0.resize(size) }
    fn set_bounds(&mut self, bounds: Bounds<Pixels>, _display_id: Option<DisplayId>) { self.0.set_bounds(bounds, _display_id) }
    fn scale_factor(&self) -> f32 { self.0.scale_factor() }
    fn appearance(&self) -> WindowAppearance { self.0.appearance() }
    fn display(&self) -> Option<Rc<dyn PlatformDisplay>> { self.0.display() }
    fn mouse_position(&self) -> Point<Pixels> { self.0.mouse_position() }
    fn modifiers(&self) -> Modifiers { self.0.modifiers() }
    fn capslock(&self) -> Capslock { self.0.capslock() }
    fn set_input_handler(&mut self, input_handler: PlatformInputHandler) { self.0.set_input_handler(input_handler) }
    fn take_input_handler(&mut self) -> Option<PlatformInputHandler> { self.0.take_input_handler() }
    fn prompt( &self, level: PromptLevel, msg: &str, detail: Option<&str>, answers: &[PromptButton], ) -> Option<oneshot::Receiver<usize>> { self.0.prompt(level, msg, detail, answers) }
    fn activate(&self) { self.0.activate() }
    fn request_attention(&self) { self.0.request_attention() }
    fn is_active(&self) -> bool { self.0.is_active() }
    fn visibility(&self) -> WindowVisibility { self.0.visibility() }
    fn is_hovered(&self) -> bool { self.0.is_hovered() }
    fn background_appearance(&self) -> WindowBackgroundAppearance { self.0.background_appearance() }
    fn set_background_appearance(&self, background_appearance: WindowBackgroundAppearance) { self.0.set_background_appearance(background_appearance) }
    fn get_title(&self) -> String { self.0.get_title() }
    fn set_title(&mut self, title: &str) { self.0.set_title(title) }
    fn set_native_titlebar_visibility(&self, _visible: bool) { self.0.set_native_titlebar_visibility(_visible) }
    fn titlebar_double_click(&self, _is_resizable: bool, _is_minimizable: bool) { self.0.titlebar_double_click(_is_resizable, _is_minimizable) }
    fn minimize(&self) { self.0.minimize() }
    fn zoom(&self) { self.0.zoom() }
    fn toggle_fullscreen(&self) { self.0.toggle_fullscreen() }
    fn is_fullscreen(&self) -> bool { self.0.is_fullscreen() }
    fn frame_waker(&self) -> Option<Rc<dyn Fn()>> { self.0.frame_waker() }
    fn on_input(&self, callback: Box<dyn FnMut(PlatformInput) -> DispatchEventResult>) { self.0.on_input(callback) }
    fn on_active_status_change(&self, callback: Box<dyn FnMut(bool)>) { self.0.on_active_status_change(callback) }
    fn on_visibility_change(&self, callback: Box<dyn FnMut(WindowVisibility)>) { self.0.on_visibility_change(callback) }
    fn on_hover_status_change(&self, callback: Box<dyn FnMut(bool)>) { self.0.on_hover_status_change(callback) }
    fn on_resize(&self, callback: Box<dyn FnMut(Size<Pixels>, f32)>) { self.0.on_resize(callback) }
    fn on_moved(&self, callback: Box<dyn FnMut()>) { self.0.on_moved(callback) }
    fn on_display_changed(&self, callback: Box<dyn FnMut()>) { self.0.on_display_changed(callback) }
    fn on_should_close(&self, callback: Box<dyn FnMut() -> bool>) { self.0.on_should_close(callback) }
    fn on_close(&self, callback: Box<dyn FnOnce()>) { self.0.on_close(callback) }
    fn on_appearance_changed(&self, callback: Box<dyn FnMut()>) { self.0.on_appearance_changed(callback) }
    fn schedule_frame(&self) { self.0.schedule_frame() }
    fn sprite_atlas(&self) -> Rc<dyn PlatformAtlas> { self.0.sprite_atlas() }
    fn is_subpixel_rendering_supported(&self) -> bool { self.0.is_subpixel_rendering_supported() }
    fn gpu_specs(&self) -> Option<GpuSpecs> { self.0.gpu_specs() }
    fn supports_backdrop_effects(&self) -> bool { if super::apart::on() { super::apart::draws_effects() } else { self.0.supports_backdrop_effects() } }
    fn prepare_effect_shader(&self, _shader: EffectShader, _entry_points: EffectEntryPoints) { self.0.prepare_effect_shader(_shader, _entry_points) }
    fn show_window_menu(&self, _position: Point<Pixels>) { self.0.show_window_menu(_position) }
    fn window_controls(&self) -> WindowControls { self.0.window_controls() }
    fn on_hit_test_window_control( &self, _callback: Box<dyn FnMut() -> Option<gpui::WindowControlArea>>, ) { self.0.on_hit_test_window_control(_callback) }
    fn start_window_move(&self) { self.0.start_window_move() }
    fn start_window_resize(&self, _edge: ResizeEdge) { self.0.start_window_resize(_edge) }
    fn can_start_external_drag(&self) -> bool { self.0.can_start_external_drag() }
    fn start_external_drag(&self, _payload: &ExternalDragPayload) -> bool { self.0.start_external_drag(_payload) }
    fn update_ime_position(&self, _bounds: Bounds<Pixels>) { self.0.update_ime_position(_bounds) }
    fn play_system_bell(&self) { self.0.play_system_bell() }
    fn a11y_init(&self, _callbacks: A11yCallbacks) { self.0.a11y_init(_callbacks) }
    fn a11y_tree_update(&self, _tree_update: gpui::accesskit::TreeUpdate) { self.0.a11y_tree_update(_tree_update) }
    fn a11y_update_window_bounds(&self) { self.0.a11y_update_window_bounds() }
    fn set_focused_native_view(&self, _id: Option<gpui::NativeViewId>) { self.0.set_focused_native_view(_id) }
    fn on_hit_test_native_view( &self, _callback: Box<dyn FnMut(Point<Pixels>) -> Option<gpui::NativeViewId>>, ) { self.0.on_hit_test_native_view(_callback) }
    fn on_native_view_focused(&self, _callback: Box<dyn FnMut(gpui::NativeViewId)>) { self.0.on_native_view_focused(_callback) }
    fn on_key_down_before_native_view( &self, _callback: Box<dyn FnMut(gpui::KeyDownEvent) -> bool>, ) { self.0.on_key_down_before_native_view(_callback) }
    fn can_preview_files(&self) -> bool { self.0.can_preview_files() }
    fn preview_file(&self, _path: &Path, _dismiss_keystrokes: Vec<KeybindingKeystroke>) { self.0.preview_file(_path, _dismiss_keystrokes) }
    fn native_window_state(&self) -> Option<Vec<u8>> { self.0.native_window_state() }
    fn restore_native_window_state(&self, _state: &[u8]) { self.0.restore_native_window_state(_state) }
    fn window_decorations(&self) -> Decorations { self.0.window_decorations() }
    fn on_button_layout_changed(&self, _callback: Box<dyn FnMut()>) { self.0.on_button_layout_changed(_callback) }
    fn set_client_inset(&self, _inset: Pixels) { self.0.set_client_inset(_inset) }
    fn set_app_id(&mut self, _app_id: &str) { self.0.set_app_id(_app_id) }
    fn set_input_region(&self, _region: Option<&[Bounds<Pixels>]>) { self.0.set_input_region(_region) }
    fn insets(&self) -> WindowInsets { self.0.insets() }
    fn on_insets_changed(&self, _callback: Box<dyn FnMut(WindowInsets)>) { self.0.on_insets_changed(_callback) }
    fn show_soft_keyboard(&self) { self.0.show_soft_keyboard() }
    fn hide_soft_keyboard(&self) { self.0.hide_soft_keyboard() }
    fn set_text_input_configuration(&mut self, _configuration: TextInputConfiguration) { self.0.set_text_input_configuration(_configuration) }
    fn text_input_state_changed(&self, _change: TextInputStateChange) { self.0.text_input_state_changed(_change) }
    fn set_back_handler(&self, _callback: Box<dyn FnMut()>) { self.0.set_back_handler(_callback) }
    fn set_back_enabled(&self, _enabled: bool) { self.0.set_back_enabled(_enabled) }
    fn visual_viewport_bounds(&self) -> Bounds<Pixels> { self.0.visual_viewport_bounds() }
    fn on_visual_viewport_changed(&self, _callback: Box<dyn FnMut()>) { self.0.on_visual_viewport_changed(_callback) }
    fn prepare_frame(&self) -> bool { self.0.prepare_frame() }
    fn request_decorations(&self, decorations: WindowDecorations) { self.0.request_decorations(decorations) }
    fn set_initial_position_hint(&self) -> gpui::Result<()> { self.0.set_initial_position_hint() }
    fn map_window(&mut self) -> gpui::Result<()> { self.0.map_window() }
    fn set_exclusive_zone(&self, zone: Pixels) { self.0.set_exclusive_zone(zone) }
    fn set_exclusive_edge(&self, edge: gpui::layer_shell::Anchor) { self.0.set_exclusive_edge(edge) }
    fn set_client_corner_radii(&self, radii: Corners<Pixels>) { self.0.set_client_corner_radii(radii) }
    #[cfg(feature = "capture")]
    fn render_to_image(&self, _scene: &Scene) -> gpui::Result<gpui::BgraImage> { self.0.render_to_image(_scene) }
}

#[cfg(test)]
mod tests {
    use std::process::Command;

    fn source() -> String {
        let manifest = concat!(env!("CARGO_MANIFEST_DIR"), "/Cargo.toml");
        let found = Command::new(env!("CARGO")).args(["metadata", "--format-version=1", "--offline", "--manifest-path", manifest]).output().unwrap();
        assert!(found.status.success(), "{}", String::from_utf8_lossy(&found.stderr));
        let tree: gpui::private::serde_json::Value = gpui::private::serde_json::from_slice(&found.stdout).unwrap();
        let package = tree["packages"].as_array().unwrap().iter().find(|p| p["name"] == "gpui").unwrap();
        let folder = std::path::Path::new(package["manifest_path"].as_str().unwrap()).parent().unwrap().join("src/platform.rs");
        std::fs::read_to_string(folder).unwrap()
    }

    fn methods(source: &str, start: &str) -> Vec<String> {
        let body = source.split_once(start).unwrap().1.split("\n}").next().unwrap();
        let mut elsewhere = false;
        let mut found = vec![];
        for line in body.lines().filter_map(|l| l.strip_prefix("    ")) {
            if line.starts_with("#[cfg(") {
                elsewhere = line.contains("\"macos\"") || line.contains("\"windows\"");
            } else if let Some(rest) = line.strip_prefix("unsafe ").unwrap_or(line).strip_prefix("fn ") {
                if !elsewhere {
                    found.push(rest.split(['(', '<']).next().unwrap().to_owned());
                }
                elsewhere = false;
            }
        }
        found
    }

    #[test]
    fn hands_every_method_on() {
        let (theirs, ours) = (source(), include_str!("host.rs"));
        let left_out = [
            "background_executor", "set_menus", "get_menus", "keyboard_mapper", "debug_state", "attach_native_view",
        ];
        for (theirs_at, ours_at, least) in [("pub trait Platform: ", "impl Platform for Host {", 60), ("pub trait PlatformWindow: ", "impl PlatformWindow for Pane {", 80)] {
            let (wanted, made) = (methods(&theirs, theirs_at), methods(ours, ours_at));
            assert!(wanted.len() > least, "{wanted:?}");
            let missing: Vec<_> = wanted.iter().filter(|m| !made.contains(m) && !left_out.contains(&m.as_str())).collect();
            assert!(missing.is_empty(), "{ours_at} {missing:?}");
        }
    }
}
