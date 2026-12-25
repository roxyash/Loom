import sys
p = sys.argv[1]; s = open(p).read()
def put(a, b):
    global s
    assert s.count(a) == 1, a; s = s.replace(a, b)
put("    use gpui::{AppContext, BgraImage, Context, ImageFrame, IntoElement, Render, RenderImage, Styled, TestAppContext, Window, canvas, size};\n    use std::{sync::Arc, time::Duration};\n",
"""    use gpui::{AppContext, AtlasKey, AtlasTextureId, AtlasTile, BgraImage, Context, DevicePixels, ImageFrame, IntoElement, PlatformAtlas, PlatformHeadlessRenderer, Render, RenderImage, Size, Styled, TestAppContext, Window, canvas, size};
    use gpui_renderer_cpu::{Canvas, CpuRenderer};
    use std::{borrow::Cow, cell::{Cell, RefCell}, rc::Rc, sync::Arc, time::Duration};
""")
put("    #[test]\n    fn a_box_is_under_a_photo_when_it_has_no_device_pixel_of_its_own() {\n", r'''    type Upload<'a> = gpui::Result<Option<(Size<DevicePixels>, Cow<'a, [u8]>)>>;

    #[derive(Clone, Default)]
    struct Notes {
        is_full: Rc<Cell<bool>>,
        quads: Rc<RefCell<Vec<usize>>>,
    }

    struct Atlas(Rc<dyn PlatformAtlas>, Notes);

    impl PlatformAtlas for Atlas {
        fn get_or_insert_with<'a>(&self, key: AtlasKey, build: &mut dyn FnMut() -> Upload<'a>) -> gpui::Result<Option<AtlasTile>> {
            if self.1.is_full.get() { Err(std::io::Error::other("the atlas is full").into()) } else { self.0.get_or_insert_with(key, build) }
        }

        fn remove(&self, key: &AtlasKey) {
            self.0.remove(key);
        }

        fn remove_where(&self, predicate: &mut dyn FnMut(&AtlasKey) -> bool) {
            self.0.remove_where(predicate);
        }

        fn texture_bytes(&self, texture_id: AtlasTextureId) -> usize {
            self.0.texture_bytes(texture_id)
        }

        fn take_glyphs_invalidated(&self) -> bool {
            self.0.take_glyphs_invalidated()
        }
    }

    struct Partly {
        renderer: CpuRenderer,
        pixels: Vec<u32>,
        notes: Notes,
    }

    impl PlatformHeadlessRenderer for Partly {
        fn render_scene_to_image(&mut self, scene: &gpui::Scene, size: Size<DevicePixels>) -> gpui::Result<BgraImage> {
            let [width, height] = [size.width, size.height].map(|side| side.0 as usize);
            self.pixels.resize(width * height, 0);
            self.renderer.draw(scene, Canvas::new(&mut self.pixels, width, height), 1);
            self.notes.quads.borrow_mut().push(scene.quads.len());
            BgraImage::from_bgra(width as u32, height as u32, self.pixels.iter().flat_map(|pixel| pixel.to_le_bytes()).collect())
        }

        fn render_scene(&mut self, _: &gpui::Scene, _: Size<DevicePixels>) -> gpui::Result<()> {
            Ok(())
        }

        fn sprite_atlas(&self) -> Rc<dyn PlatformAtlas> {
            Rc::new(Atlas(self.renderer.sprite_atlas().clone(), self.notes.clone()))
        }

        fn supports_backdrop_effects(&self) -> bool {
            false
        }
    }

    fn copy(item: &Item) -> Item {
        let shape = match &item.shape {
            Shape::Quad(bounds, radii, fill, edges, border) => Shape::Quad(*bounds, *radii, *fill, *edges, *border),
            Shape::Image(draw) => Shape::Image(media::Draw { bounds: draw.bounds, image: draw.image, radii: draw.radii, opacity: draw.opacity, data: Arc::clone(&draw.data) }),
            _ => panic!(),
        };
        Item { clip: item.clip, shape, curve: item.curve }
    }

    struct Film {
        cx: TestAppContext,
        window: gpui::WindowHandle<Shown>,
        scale: f32,
        notes: Notes,
    }

    impl Film {
        fn new(scale: f32) -> Self {
            let notes = Notes::default();
            let kept = notes.clone();
            let factory = move || Ok(Some(Box::new(Partly { renderer: CpuRenderer::default(), pixels: Vec::new(), notes: kept.clone() }) as Box<dyn PlatformHeadlessRenderer>));
            let mut cx = TestAppContext::builder().with_text_system(gpui_platform::current_text_system()).with_renderer_factory(factory).build();
            let scene = Self::scene(&[], scale, false);
            let window = cx.open_headless_window(size(px(WIDE), px(HIGH)), |_, cx| cx.new(|_| Shown(scene))).unwrap();
            cx.platform().window(window.into()).unwrap().simulate_scale_factor_change(scale);
            Self { cx, window, scale, notes }
        }

        fn scene(items: &[Item], scale: f32, is_apart: bool) -> Scene {
            reset();
            begin(rect(0., 0., WIDE, HIGH), scale);
            loom_quad(0., 0., WIDE, HIGH, 0., 0., 0., 0., 0xe8e2d0ff, 0., 0);
            for item in items {
                if is_apart {
                    loom_quad(0., 0., 1., 1., 0., 0., 0., 0., 0, 0., 0);
                }
                STAGE.with_borrow_mut(|s| s.frame.items.push(copy(item)));
            }
            end()
        }

        fn show(&mut self, items: &[Item], is_apart: bool) -> (Vec<u8>, usize) {
            let scene = Self::scene(items, self.scale, is_apart);
            self.cx.update_window(self.window.into(), |view, window, cx| {
                view.downcast::<Shown>().unwrap().update(cx, |shown, cx| {
                    shown.0 = scene;
                    cx.notify();
                });
                window.draw(cx).clear(cx);
            }).unwrap();
            let picture = self.cx.capture_screenshot(self.window.into()).unwrap().into_bytes();
            (picture, self.notes.quads.borrow().last().copied().unwrap() - 1)
        }
    }

    #[test]
    fn a_box_comes_back_when_the_photo_over_it_goes_moves_or_lets_light_through() {
        let _guard = exclusive();
        for scale in SCALES {
            let [under, one] = PHOTO.items();
            let [_, other] = PHOTO.items();
            let [_, clear] = Photo { has_hole: true, ..PHOTO }.items();
            let mut aside = copy(&one);
            let Shape::Image(draw) = &mut aside.shape else { panic!() };
            (draw.bounds.origin.x, draw.image.origin.x) = (px(60.3), px(60.3));
            let mut fresh = Film::new(scale);
            let mut film = Film::new(scale);
            let mut frame = |photo: Option<&Item>, is_drawn: bool| {
                let items: Vec<_> = [Some(&under), photo].into_iter().flatten().map(copy).collect();
                let (picture, boxes) = film.show(&items, false);
                assert!(picture == fresh.show(&items, true).0, "{scale}");
                assert_eq!(boxes, usize::from(is_drawn), "{scale}");
            };
            for (photo, is_drawn) in [(None, true), (Some(&one), false), (Some(&one), false), (None, true), (Some(&one), false), (Some(&clear), true), (Some(&other), false), (Some(&clear), true), (Some(&aside), true), (Some(&one), false), (None, true)] {
                frame(photo, is_drawn);
            }
            for turn in 0..6 {
                let [_, live] = Photo { has_hole: turn % 2 == 1, ..PHOTO }.items();
                frame(Some(&live), turn % 2 == 1);
            }
        }
        reset();
    }

    #[test]
    fn a_box_is_drawn_while_the_photo_over_it_finds_no_place() {
        let _guard = exclusive();
        let [under, photo] = PHOTO.items();
        let mut film = Film::new(1.);
        film.notes.is_full.set(true);
        let alone = film.show(std::slice::from_ref(&under), false).0;
        let items = [under, photo];
        film.show(&items, false);
        for _ in 0..3 {
            assert!(film.show(&items, false) == (alone.clone(), 1));
        }
        reset();
    }

    #[test]
    fn a_box_is_under_a_photo_when_it_has_no_device_pixel_of_its_own() {
''')
open(p, "w").write(s)
