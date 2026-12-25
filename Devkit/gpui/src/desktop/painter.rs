use super::{bitmap::Bitmap, glass::Glass};
use gpui::{BackdropEffect, EffectContents, EffectFormat, EffectImage, EffectTexture};
use std::{
    cell::RefCell,
    collections::HashMap,
    rc::Rc,
    sync::{Arc, Weak},
};

struct Made<S, T>(HashMap<*const S, (Weak<S>, Rc<T>)>);

impl<S, T> Default for Made<S, T> {
    fn default() -> Self {
        Self(HashMap::new())
    }
}

impl<S, T> Made<S, T> {
    fn get(&self, source: &Arc<S>) -> Option<Rc<T>> {
        self.0.get(&Arc::as_ptr(source)).map(|(_, made)| Rc::clone(made))
    }

    fn keep(&mut self, source: &Arc<S>, made: T) -> Rc<T> {
        let made = Rc::new(made);
        self.0.insert(Arc::as_ptr(source), (Arc::downgrade(source), Rc::clone(&made)));
        made
    }

    fn sweep(&mut self) {
        self.0.retain(|_, (source, _)| source.strong_count() > 0);
    }
}

thread_local! {
    static IMAGES: RefCell<Made<Bitmap, EffectImage>> = RefCell::default();
    static EFFECTS: RefCell<Made<Glass, BackdropEffect>> = RefCell::default();
}

pub fn image(bitmap: &Arc<Bitmap>) -> Rc<EffectImage> {
    IMAGES.with_borrow_mut(|images| {
        images.get(bitmap).unwrap_or_else(|| {
            let texture = EffectTexture { size: bitmap.size, format: EffectFormat::Rgba8Unorm, mip_levels: 1 };
            images.keep(bitmap, EffectImage { texture, contents: EffectContents::Pixels(bitmap.pixels.clone()) })
        })
    })
}

pub fn effect(glass: &Arc<Glass>) -> Option<Rc<BackdropEffect>> {
    EFFECTS.with_borrow_mut(|effects| effects.get(glass).or_else(|| Some(effects.keep(glass, glass.decode()?))))
}

pub fn sweep() {
    IMAGES.with_borrow_mut(Made::sweep);
    EFFECTS.with_borrow_mut(Made::sweep);
}

pub fn reset() {
    IMAGES.take();
    EFFECTS.take();
}

#[cfg(test)]
pub fn count() -> usize {
    IMAGES.with_borrow(|images| images.0.len()) + EFFECTS.with_borrow(|effects| effects.0.len())
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::thread;

    fn pixels(image: &EffectImage) -> &[u8] {
        match &image.contents {
            EffectContents::Pixels(pixels) => pixels,
            _ => unreachable!(),
        }
    }

    #[test]
    fn a_bitmap_has_one_image_until_the_painter_sweeps_after_its_last_owner() {
        reset();
        let bitmap = Bitmap::new([1, 2], vec![7; 8]);
        assert_eq!(count(), 0);
        let made = image(&bitmap);
        assert_eq!((made.texture.size, pixels(&made)), ([1, 2], &[7; 8][..]));
        let other = Arc::clone(&bitmap);
        drop(bitmap);
        sweep();
        assert!(Rc::ptr_eq(&made, &image(&other)));
        assert_eq!((count(), Rc::strong_count(&made)), (1, 2));
        drop(other);
        sweep();
        assert_eq!((count(), Rc::strong_count(&made)), (0, 1));
    }

    #[test]
    fn every_thread_that_paints_a_bitmap_gets_its_pixels() {
        let bitmap = Bitmap::new([1, 1], vec![1, 2, 3, 4]);
        let sent = Arc::clone(&bitmap);
        assert_eq!(thread::spawn(move || pixels(&image(&sent)).to_vec()).join().unwrap(), [1, 2, 3, 4]);
        assert_eq!((pixels(&image(&bitmap)), &bitmap.pixels[..]), (&[1, 2, 3, 4][..], &[1, 2, 3, 4][..]));
        reset();
        assert_eq!(count(), 0);
    }

    #[test]
    fn an_image_goes_even_if_another_thread_lets_go_last() {
        reset();
        let bitmap = Bitmap::new([1, 1], vec![1, 2, 3, 4]);
        let made = Rc::downgrade(&image(&bitmap));
        thread::spawn(move || drop(bitmap)).join().unwrap();
        assert!(made.upgrade().is_some());
        sweep();
        assert!(made.upgrade().is_none());
        assert_eq!(count(), 0);
    }
}
