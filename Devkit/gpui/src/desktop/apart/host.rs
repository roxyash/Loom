use super::room::Stand;
use futures::channel::oneshot;
use gpui::*;
use raw_window_handle::{DisplayHandle, HandleError, HasDisplayHandle, HasWindowHandle, WindowHandle as Handle};
use std::{
    ffi::OsString,
    path::{Path, PathBuf},
    rc::Rc,
    sync::Arc,
};
#[cfg(target_os = "windows")]
use {smallvec::SmallVec, windows::Win32::Foundation::HWND};

pub struct Host(pub Rc<dyn Platform>);

enum Side {
    Front(WindowId),
    Behind(Rc<Stand>),
}

pub struct Pane {
    side: Side,
    window: Box<dyn PlatformWindow>,
}

impl Pane {
    fn front(window: Box<dyn PlatformWindow>, id: WindowId) -> Self {
        Self { side: Side::Front(id), window }
    }

    pub fn whole(id: WindowId, options: RequestFrameOptions) -> RequestFrameOptions {
        RequestFrameOptions { force_render: options.force_render || super::has_ended(id), ..options }
    }

    pub fn behind(window: Box<dyn PlatformWindow>, stand: Rc<Stand>) -> Self {
        Self { side: Side::Behind(stand), window }
    }

    fn stand(&self) -> Option<&Stand> {
        match &self.side {
            Side::Front(_) => None,
            Side::Behind(stand) => Some(stand),
        }
    }

    fn present_below(&self, id: WindowId) -> DrawOutcome {
        super::present_below(id, || self.window.draw_if_changed(&Scene::default()))
    }

    fn present(&self, scene: &Scene, draw: impl FnOnce(&dyn PlatformWindow) -> DrawOutcome) -> DrawOutcome {
        match &self.side {
            Side::Behind(stand) => stand.draw(scene),
            Side::Front(id) if super::is_running(*id) => self.present_below(*id),
            Side::Front(_) => {
                let outcome = draw(&*self.window);
                #[cfg(feature = "capture")]
                super::times::drawn();
                outcome
            }
        }
    }
}

impl Drop for Pane {
    fn drop(&mut self) {
        if let Side::Front(id) = self.side {
            super::close(id);
        }
    }
}

impl HasWindowHandle for Pane {
    fn window_handle(&self) -> std::result::Result<Handle<'_>, HandleError> {
        self.window.window_handle()
    }
}

impl HasDisplayHandle for Pane {
    fn display_handle(&self) -> std::result::Result<DisplayHandle<'_>, HandleError> {
        self.window.display_handle()
    }
}

#[rustfmt::skip]
impl Platform for Host {
    fn open_window(&self, handle: AnyWindowHandle, options: WindowParams) -> Result<Box<dyn PlatformWindow>> {
        Ok(Box::new(Pane::front(self.0.open_window(handle, options)?, handle.window_id())))
    }
    fn platform_info(&self) -> PlatformInfo { self.0.platform_info() }
    fn foreground_executor(&self) -> ForegroundExecutor { self.0.foreground_executor() }
    fn text_system(&self) -> Arc<dyn PlatformTextSystem> { self.0.text_system() }
    fn run(&self, on_finish_launching: Box<dyn 'static + FnOnce()>) { self.0.run(on_finish_launching) }
    fn quit(&self) { self.0.quit() }
    fn set_initial_windowing(&self, request: WindowingRequest) { self.0.set_initial_windowing(request) }
    fn request_windowing(&self, request: WindowingRequest) -> Task<Result<()>> { self.0.request_windowing(request) }
    fn restart(&self, binary_path: Option<PathBuf>, arguments: Vec<OsString>) { self.0.restart(binary_path, arguments) }
    fn activate(&self, ignoring_other_apps: bool) { self.0.activate(ignoring_other_apps) }
    fn displays(&self) -> Vec<Rc<dyn PlatformDisplay>> { self.0.displays() }
    fn primary_display(&self) -> Option<Rc<dyn PlatformDisplay>> { self.0.primary_display() }
    fn on_displays_changed(&self, callback: Box<dyn FnMut()>) { self.0.on_displays_changed(callback) }
    fn active_window(&self) -> Option<AnyWindowHandle> { self.0.active_window() }
    fn window_stack(&self) -> Option<Vec<AnyWindowHandle>> { self.0.window_stack() }
    fn window_appearance(&self) -> WindowAppearance { self.0.window_appearance() }
    fn set_window_appearance(&self, appearance: Option<WindowAppearance>) { self.0.set_window_appearance(appearance) }
    fn button_layout(&self) -> Option<WindowButtonLayout> { self.0.button_layout() }
    fn text_scale_factor(&self) -> f32 { self.0.text_scale_factor() }
    fn on_text_scale_factor_change(&self, callback: Box<dyn FnMut()>) { self.0.on_text_scale_factor_change(callback) }
    fn open_url(&self, url: &str) { self.0.open_url(url) }
    fn on_open_urls(&self, callback: Box<dyn FnMut(Vec<String>)>) { self.0.on_open_urls(callback) }
    fn register_url_scheme(&self, url: &str) -> Task<Result<()>> { self.0.register_url_scheme(url) }
    fn prompt_for_paths(&self, options: PathPromptOptions) -> oneshot::Receiver<Result<Option<Vec<PathBuf>>>> { self.0.prompt_for_paths(options) }
    fn prompt_for_new_path(&self, directory: &Path, suggested_name: Option<&str>) -> oneshot::Receiver<Result<Option<PathBuf>>> { self.0.prompt_for_new_path(directory, suggested_name) }
    fn can_select_mixed_files_and_dirs(&self) -> bool { self.0.can_select_mixed_files_and_dirs() }
    fn reveal_path(&self, path: &Path) { self.0.reveal_path(path) }
    fn open_with_system(&self, path: &Path) { self.0.open_with_system(path) }
    fn add_recent_document(&self, path: &Path) { self.0.add_recent_document(path) }
    fn on_quit(&self, callback: Box<dyn FnMut() -> bool>) { self.0.on_quit(callback) }
    fn on_reopen(&self, callback: Box<dyn FnMut()>) { self.0.on_reopen(callback) }
    fn on_system_sleep(&self, callback: Box<dyn FnMut()>) { self.0.on_system_sleep(callback) }
    fn on_system_wake(&self, callback: Box<dyn FnMut()>) { self.0.on_system_wake(callback) }
    fn on_app_lifecycle(&self, callback: Box<dyn FnMut(AppLifecyclePhase)>) { self.0.on_app_lifecycle(callback) }
    fn on_memory_warning(&self, callback: Box<dyn FnMut()>) { self.0.on_memory_warning(callback) }
    fn install_menus(&self, menus: &[Menu], keymap: &Keymap) { self.0.install_menus(menus, keymap) }
    fn set_dock_menu(&self, menu: Vec<MenuItem>, keymap: &Keymap) { self.0.set_dock_menu(menu, keymap) }
    fn on_app_menu_action(&self, callback: Box<dyn FnMut(&dyn Action)>) { self.0.on_app_menu_action(callback) }
    fn on_will_open_app_menu(&self, callback: Box<dyn FnMut()>) { self.0.on_will_open_app_menu(callback) }
    fn on_validate_app_menu_command(&self, callback: Box<dyn FnMut(&dyn Action) -> Option<MenuCommandState>>) { self.0.on_validate_app_menu_command(callback) }
    fn thermal_state(&self) -> ThermalState { self.0.thermal_state() }
    fn on_thermal_state_change(&self, callback: Box<dyn FnMut()>) { self.0.on_thermal_state_change(callback) }
    fn prevent_app_nap(&self, reason: &str) -> ActivityGuard { self.0.prevent_app_nap(reason) }
    fn prevent_idle_sleep(&self, reason: &str) -> Task<Result<ActivityGuard>> { self.0.prevent_idle_sleep(reason) }
    fn power_mode(&self) -> PowerMode { self.0.power_mode() }
    fn on_power_mode_change(&self, callback: Box<dyn FnMut()>) { self.0.on_power_mode_change(callback) }
    fn set_app_identity(&self, identifier: &str, name: &str) { self.0.set_app_identity(identifier, name) }
    fn show_system_notification(&self, notification: SystemNotification) { self.0.show_system_notification(notification) }
    fn dismiss_system_notification(&self, tag: &str) -> Task<()> { self.0.dismiss_system_notification(tag) }
    fn on_system_notification_response(&self, callback: Box<dyn FnMut(SystemNotificationResponse)>) { self.0.on_system_notification_response(callback) }
    fn compositor_name(&self) -> &'static str { self.0.compositor_name() }
    fn graphical_environment(&self) -> Option<GraphicalEnvironment> { self.0.graphical_environment() }
    fn app_path(&self) -> Result<PathBuf> { self.0.app_path() }
    fn path_for_auxiliary_executable(&self, name: &str) -> Result<PathBuf> { self.0.path_for_auxiliary_executable(name) }
    fn set_cursor_style(&self, style: CursorStyle) { self.0.set_cursor_style(style) }
    fn hide_cursor_until_mouse_moves(&self) { self.0.hide_cursor_until_mouse_moves() }
    fn is_cursor_visible(&self) -> bool { self.0.is_cursor_visible() }
    fn should_auto_hide_scrollbars(&self) -> bool { self.0.should_auto_hide_scrollbars() }
    fn read_clipboard(&self, kind: ClipboardKind) -> Option<ClipboardItem> { self.0.read_clipboard(kind) }
    fn write_clipboard(&self, kind: ClipboardKind, item: ClipboardItem) { self.0.write_clipboard(kind, item) }
    fn set_clipboard_image_preferences(&self, preferences: ClipboardImagePreferences) { self.0.set_clipboard_image_preferences(preferences) }
    fn read_clipboard_async(&self, kind: ClipboardKind) -> Task<Result<Option<ClipboardItem>, ClipboardReadError>> { self.0.read_clipboard_async(kind) }
    fn write_credentials(&self, key: &str, username: &str, password: &[u8]) -> Task<Result<()>> { self.0.write_credentials(key, username, password) }
    fn write_credentials_if_not_exists(&self, key: &str, username: &str, password: &[u8]) -> Task<Result<bool>> { self.0.write_credentials_if_not_exists(key, username, password) }
    fn read_credentials(&self, key: &str) -> Task<Result<Option<(String, Vec<u8>)>>> { self.0.read_credentials(key) }
    fn delete_credentials(&self, key: &str) -> Task<Result<()>> { self.0.delete_credentials(key) }
    fn keyboard_layout(&self) -> Box<dyn PlatformKeyboardLayout> { self.0.keyboard_layout() }
    fn on_keyboard_layout_change(&self, callback: Box<dyn FnMut()>) { self.0.on_keyboard_layout_change(callback) }
    fn gestures(&self) -> Option<Rc<dyn PlatformGestures>> { self.0.gestures() }
    #[cfg(target_os = "macos")]
    fn set_activation_policy(&self, policy: ActivationPolicy) { self.0.set_activation_policy(policy) }
    #[cfg(target_os = "macos")]
    fn hide(&self) { self.0.hide() }
    #[cfg(target_os = "macos")]
    fn hide_other_apps(&self) { self.0.hide_other_apps() }
    #[cfg(target_os = "macos")]
    fn unhide_other_apps(&self) { self.0.unhide_other_apps() }
    #[cfg(target_os = "windows")]
    fn perform_dock_menu_action(&self, action: usize) { self.0.perform_dock_menu_action(action) }
    #[cfg(target_os = "windows")]
    fn update_jump_list(&self, menus: Vec<MenuItem>, entries: Vec<SmallVec<[PathBuf; 2]>>) -> Task<Vec<SmallVec<[PathBuf; 2]>>> { self.0.update_jump_list(menus, entries) }
}

#[rustfmt::skip]
impl PlatformWindow for Pane {
    fn on_request_frame(&self, mut callback: Box<dyn FnMut(RequestFrameOptions)>) {
        match &self.side {
            Side::Behind(stand) => drop(stand.on_frame.replace(Some(callback))),
            Side::Front(id) => {
                let id = *id;
                self.window.on_request_frame(Box::new(move |options| super::requested(id, options.require_presentation, || callback(Self::whole(id, options)))));
            }
        }
    }
    fn draw(&self, scene: &Scene) -> DrawOutcome { self.present(scene, |window| window.draw(scene)) }
    fn draw_if_changed(&self, scene: &Scene) -> DrawOutcome { self.present(scene, |window| window.draw_if_changed(scene)) }
    fn bounds(&self) -> Bounds<Pixels> { self.stand().map_or_else(|| self.window.bounds(), Stand::bounds) }
    fn is_maximized(&self) -> bool { self.window.is_maximized() }
    fn window_bounds(&self) -> WindowBounds { self.stand().map_or_else(|| self.window.window_bounds(), |stand| WindowBounds::Windowed(stand.bounds())) }
    fn inner_window_bounds(&self) -> WindowBounds { self.stand().map_or_else(|| self.window.inner_window_bounds(), |stand| WindowBounds::Windowed(stand.bounds())) }
    fn content_size(&self) -> Size<Pixels> { self.stand().map_or_else(|| self.window.content_size(), |stand| stand.size.get()) }
    fn resize(&mut self, size: Size<Pixels>) { self.window.resize(size) }
    fn set_bounds(&mut self, bounds: Bounds<Pixels>, display_id: Option<DisplayId>) { self.window.set_bounds(bounds, display_id) }
    fn scale_factor(&self) -> f32 { self.stand().map_or_else(|| self.window.scale_factor(), |stand| stand.scale.get()) }
    fn appearance(&self) -> WindowAppearance { self.window.appearance() }
    fn display(&self) -> Option<Rc<dyn PlatformDisplay>> { self.window.display() }
    fn mouse_position(&self) -> Point<Pixels> { self.window.mouse_position() }
    fn modifiers(&self) -> Modifiers { self.window.modifiers() }
    fn capslock(&self) -> Capslock { self.window.capslock() }
    fn set_input_handler(&mut self, input_handler: PlatformInputHandler) { self.window.set_input_handler(input_handler) }
    fn take_input_handler(&mut self) -> Option<PlatformInputHandler> { self.window.take_input_handler() }
    fn prompt(&self, level: PromptLevel, msg: &str, detail: Option<&str>, answers: &[PromptButton]) -> Option<oneshot::Receiver<usize>> { self.window.prompt(level, msg, detail, answers) }
    fn activate(&self) { self.window.activate() }
    fn request_attention(&self) { self.window.request_attention() }
    fn is_active(&self) -> bool { self.stand().is_some() || self.window.is_active() }
    fn visibility(&self) -> WindowVisibility { self.stand().map_or_else(|| self.window.visibility(), |_| WindowVisibility::Visible) }
    fn is_hovered(&self) -> bool { self.window.is_hovered() }
    fn background_appearance(&self) -> WindowBackgroundAppearance { self.window.background_appearance() }
    fn set_background_appearance(&self, background_appearance: WindowBackgroundAppearance) { self.window.set_background_appearance(background_appearance) }
    fn get_title(&self) -> String { self.window.get_title() }
    fn set_title(&mut self, title: &str) { self.window.set_title(title) }
    fn set_native_titlebar_visibility(&self, visible: bool) { self.window.set_native_titlebar_visibility(visible) }
    fn titlebar_double_click(&self, is_resizable: bool, is_minimizable: bool) { self.window.titlebar_double_click(is_resizable, is_minimizable) }
    fn minimize(&self) { self.window.minimize() }
    fn zoom(&self) { self.window.zoom() }
    fn toggle_fullscreen(&self) { self.window.toggle_fullscreen() }
    fn is_fullscreen(&self) -> bool { self.window.is_fullscreen() }
    fn frame_waker(&self) -> Option<Rc<dyn Fn()>> { if self.stand().is_some() { None } else { self.window.frame_waker() } }
    fn on_input(&self, callback: Box<dyn FnMut(PlatformInput) -> DispatchEventResult>) { self.window.on_input(callback) }
    fn on_active_status_change(&self, callback: Box<dyn FnMut(bool)>) { self.window.on_active_status_change(callback) }
    fn on_visibility_change(&self, callback: Box<dyn FnMut(WindowVisibility)>) { self.window.on_visibility_change(callback) }
    fn on_hover_status_change(&self, callback: Box<dyn FnMut(bool)>) { self.window.on_hover_status_change(callback) }
    fn on_resize(&self, callback: Box<dyn FnMut(Size<Pixels>, f32)>) {
        match self.stand() {
            Some(stand) => drop(stand.on_resize.replace(Some(callback))),
            None => self.window.on_resize(callback),
        }
    }
    fn on_moved(&self, callback: Box<dyn FnMut()>) { self.window.on_moved(callback) }
    fn on_display_changed(&self, callback: Box<dyn FnMut()>) { self.window.on_display_changed(callback) }
    fn on_should_close(&self, callback: Box<dyn FnMut() -> bool>) { self.window.on_should_close(callback) }
    fn on_close(&self, callback: Box<dyn FnOnce()>) { self.window.on_close(callback) }
    fn on_appearance_changed(&self, callback: Box<dyn FnMut()>) { self.window.on_appearance_changed(callback) }
    fn schedule_frame(&self) {
        match &self.side {
            Side::Behind(_) => {}
            Side::Front(id) if super::awaits_main(*id) => _ = self.present_below(*id),
            Side::Front(_) => self.window.schedule_frame(),
        }
    }
    fn sprite_atlas(&self) -> Rc<dyn PlatformAtlas> { self.stand().map_or_else(|| self.window.sprite_atlas(), |stand| stand.easel.atlas()) }
    fn is_subpixel_rendering_supported(&self) -> bool { self.stand().map_or_else(|| self.window.is_subpixel_rendering_supported(), |stand| stand.easel.draws_subpixels()) }
    fn gpu_specs(&self) -> Option<GpuSpecs> { self.stand().map_or_else(|| self.window.gpu_specs(), |stand| stand.easel.specs()) }
    fn supports_backdrop_effects(&self) -> bool { self.stand().map_or_else(|| self.window.supports_backdrop_effects(), |stand| stand.easel.draws_effects()) }
    fn prepare_effect_shader(&self, shader: EffectShader, entry_points: EffectEntryPoints) { self.window.prepare_effect_shader(shader, entry_points) }
    fn show_window_menu(&self, position: Point<Pixels>) { self.window.show_window_menu(position) }
    fn window_controls(&self) -> WindowControls { self.window.window_controls() }
    fn on_hit_test_window_control(&self, callback: Box<dyn FnMut() -> Option<WindowControlArea>>) { self.window.on_hit_test_window_control(callback) }
    fn start_window_move(&self) { self.window.start_window_move() }
    fn start_window_resize(&self, edge: ResizeEdge) { self.window.start_window_resize(edge) }
    fn can_start_external_drag(&self) -> bool { self.window.can_start_external_drag() }
    fn start_external_drag(&self, payload: &ExternalDragPayload) -> bool { self.window.start_external_drag(payload) }
    fn update_ime_position(&self, bounds: Bounds<Pixels>) { self.window.update_ime_position(bounds) }
    fn play_system_bell(&self) { self.window.play_system_bell() }
    fn a11y_init(&self, callbacks: A11yCallbacks) { self.window.a11y_init(callbacks) }
    fn a11y_tree_update(&self, tree_update: gpui::accesskit::TreeUpdate) { self.window.a11y_tree_update(tree_update) }
    fn a11y_update_window_bounds(&self) { self.window.a11y_update_window_bounds() }
    fn set_focused_native_view(&self, id: Option<NativeViewId>) { self.window.set_focused_native_view(id) }
    fn on_hit_test_native_view(&self, callback: Box<dyn FnMut(Point<Pixels>) -> Option<NativeViewId>>) { self.window.on_hit_test_native_view(callback) }
    fn on_native_view_focused(&self, callback: Box<dyn FnMut(NativeViewId)>) { self.window.on_native_view_focused(callback) }
    fn on_key_down_before_native_view(&self, callback: Box<dyn FnMut(KeyDownEvent) -> bool>) { self.window.on_key_down_before_native_view(callback) }
    fn can_preview_files(&self) -> bool { self.window.can_preview_files() }
    fn preview_file(&self, path: &Path, dismiss_keystrokes: Vec<KeybindingKeystroke>) { self.window.preview_file(path, dismiss_keystrokes) }
    fn native_window_state(&self) -> Option<Vec<u8>> { self.window.native_window_state() }
    fn restore_native_window_state(&self, state: &[u8]) { self.window.restore_native_window_state(state) }
    fn window_decorations(&self) -> Decorations { self.window.window_decorations() }
    fn on_button_layout_changed(&self, callback: Box<dyn FnMut()>) { self.window.on_button_layout_changed(callback) }
    fn set_client_inset(&self, inset: Pixels) { self.window.set_client_inset(inset) }
    fn set_app_id(&mut self, app_id: &str) { self.window.set_app_id(app_id) }
    fn set_input_region(&self, region: Option<&[Bounds<Pixels>]>) { self.window.set_input_region(region) }
    fn insets(&self) -> WindowInsets { self.window.insets() }
    fn on_insets_changed(&self, callback: Box<dyn FnMut(WindowInsets)>) { self.window.on_insets_changed(callback) }
    fn show_soft_keyboard(&self) { self.window.show_soft_keyboard() }
    fn hide_soft_keyboard(&self) { self.window.hide_soft_keyboard() }
    fn set_text_input_configuration(&mut self, configuration: TextInputConfiguration) { self.window.set_text_input_configuration(configuration) }
    fn text_input_state_changed(&self, change: TextInputStateChange) { self.window.text_input_state_changed(change) }
    fn set_back_handler(&self, callback: Box<dyn FnMut()>) { self.window.set_back_handler(callback) }
    fn set_back_enabled(&self, enabled: bool) { self.window.set_back_enabled(enabled) }
    fn visual_viewport_bounds(&self) -> Bounds<Pixels> { self.stand().map_or_else(|| self.window.visual_viewport_bounds(), Stand::bounds) }
    fn on_visual_viewport_changed(&self, callback: Box<dyn FnMut()>) { self.window.on_visual_viewport_changed(callback) }
    fn prepare_frame(&self) -> bool { self.window.prepare_frame() }
    #[cfg(target_os = "linux")]
    fn request_decorations(&self, decorations: WindowDecorations) { self.window.request_decorations(decorations) }
    #[cfg(target_os = "linux")]
    fn set_initial_position_hint(&self) -> Result<()> { self.window.set_initial_position_hint() }
    #[cfg(target_os = "linux")]
    fn map_window(&mut self) -> Result<()> { self.window.map_window() }
    #[cfg(target_os = "linux")]
    fn set_exclusive_zone(&self, zone: Pixels) { self.window.set_exclusive_zone(zone) }
    #[cfg(target_os = "linux")]
    fn set_exclusive_edge(&self, edge: layer_shell::Anchor) { self.window.set_exclusive_edge(edge) }
    #[cfg(target_os = "linux")]
    fn set_client_corner_radii(&self, radii: Corners<Pixels>) { self.window.set_client_corner_radii(radii) }
    #[cfg(target_os = "macos")]
    fn set_edited(&mut self, edited: bool) { self.window.set_edited(edited) }
    #[cfg(target_os = "macos")]
    fn set_document_path(&self, path: Option<&Path>) { self.window.set_document_path(path) }
    #[cfg(target_os = "macos")]
    fn toggle_simple_fullscreen(&self) { self.window.toggle_simple_fullscreen() }
    #[cfg(target_os = "macos")]
    fn is_simple_fullscreen(&self) -> bool { self.window.is_simple_fullscreen() }
    #[cfg(target_os = "macos")]
    fn set_traffic_light_position(&self, position: Point<Pixels>) { self.window.set_traffic_light_position(position) }
    #[cfg(target_os = "macos")]
    fn show_character_palette(&self) { self.window.show_character_palette() }
    #[cfg(target_os = "macos")]
    fn tabbed_windows(&self) -> Option<Vec<SystemWindowTab>> { self.window.tabbed_windows() }
    #[cfg(target_os = "macos")]
    fn tab_bar_visible(&self) -> bool { self.window.tab_bar_visible() }
    #[cfg(target_os = "macos")]
    fn on_move_tab_to_new_window(&self, callback: Box<dyn FnMut()>) { self.window.on_move_tab_to_new_window(callback) }
    #[cfg(target_os = "macos")]
    fn on_merge_all_windows(&self, callback: Box<dyn FnMut()>) { self.window.on_merge_all_windows(callback) }
    #[cfg(target_os = "macos")]
    fn on_select_previous_tab(&self, callback: Box<dyn FnMut()>) { self.window.on_select_previous_tab(callback) }
    #[cfg(target_os = "macos")]
    fn on_select_next_tab(&self, callback: Box<dyn FnMut()>) { self.window.on_select_next_tab(callback) }
    #[cfg(target_os = "macos")]
    fn on_toggle_tab_bar(&self, callback: Box<dyn FnMut()>) { self.window.on_toggle_tab_bar(callback) }
    #[cfg(target_os = "macos")]
    fn merge_all_windows(&self) { self.window.merge_all_windows() }
    #[cfg(target_os = "macos")]
    fn move_tab_to_new_window(&self) { self.window.move_tab_to_new_window() }
    #[cfg(target_os = "macos")]
    fn toggle_window_tab_overview(&self) { self.window.toggle_window_tab_overview() }
    #[cfg(target_os = "macos")]
    fn set_tabbing_identifier(&self, identifier: Option<String>) { self.window.set_tabbing_identifier(identifier) }
    #[cfg(target_os = "windows")]
    fn get_raw_handle(&self) -> HWND { self.window.get_raw_handle() }
    #[cfg(feature = "capture")]
    fn render_to_image(&self, scene: &Scene) -> Result<BgraImage> { self.window.render_to_image(scene) }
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

    fn methods<'a>(source: &'a str, start: &str) -> Vec<&'a str> {
        let body = source.split_once(start).unwrap().1.split("\n}").next().unwrap();
        let lines = body.lines().filter_map(|line| line.strip_prefix("    "));
        let named = lines.filter_map(|line| line.strip_prefix("unsafe ").unwrap_or(line).strip_prefix("fn "));
        named.map(|line| line.split(['(', '<']).next().unwrap()).collect()
    }

    #[test]
    fn every_method_of_every_system_is_handed_on() {
        let (theirs, ours) = (source(), include_str!("host.rs"));
        let left_out = ["background_executor", "set_menus", "get_menus", "keyboard_mapper", "debug_state", "attach_native_view"];
        for (theirs_at, ours_at, least) in [("pub trait Platform: ", "impl Platform for Host {", 60), ("pub trait PlatformWindow: ", "impl PlatformWindow for Pane {", 100)] {
            let (wanted, made) = (methods(&theirs, theirs_at), methods(ours, ours_at));
            assert!(wanted.len() > least, "{wanted:?}");
            let missing: Vec<_> = wanted.iter().filter(|name| !made.contains(name) && !left_out.contains(name)).collect();
            assert!(missing.is_empty(), "{ours_at} {missing:?}");
        }
    }
}
