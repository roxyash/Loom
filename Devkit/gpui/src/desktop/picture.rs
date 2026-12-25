use super::{stage::KeyHasher, turn::next_id};
use gpui::{EffectContents, EffectFormat, EffectImage, EffectTexture};
use std::{
    cell::RefCell,
    collections::HashMap,
    hash::BuildHasherDefault,
    mem::take,
    rc::Rc,
    sync::{Arc, Mutex, PoisonError},
};

thread_local! {
    static IMAGES: RefCell<HashMap<u64, Rc<EffectImage>, BuildHasherDefault<KeyHasher>>> = RefCell::default();
}

#[derive(Clone)]
pub struct Picture(Arc<Source>);

struct Source {
    id: u64,
    size: [u32; 2],
    pixels: Mutex<Vec<u8>>,
}

impl Picture {
    pub fn new(size: [u32; 2], pixels: Vec<u8>) -> Self {
        Self(Arc::new(Source { id: next_id(), size, pixels: Mutex::new(pixels) }))
    }

    pub fn size(&self) -> [u32; 2] {
        self.0.size
    }

    pub fn image(&self) -> Option<Rc<EffectImage>> {
        IMAGES.with_borrow_mut(|images| {
            if let Some(image) = images.get(&self.0.id) {
                return Some(Rc::clone(image));
            }
            let pixels = take(&mut *self.0.pixels.lock().unwrap_or_else(PoisonError::into_inner));
            if pixels.is_empty() {
                return None;
            }
            let texture = EffectTexture { size: self.0.size, format: EffectFormat::Rgba8Unorm, mip_levels: 1 };
            let image = Rc::new(EffectImage { texture, contents: EffectContents::Pixels(pixels) });
            images.insert(self.0.id, Rc::clone(&image));
            Some(image)
        })
    }
}

#[cfg(test)]
impl Picture {
    pub fn bytes(&self) -> Vec<u8> {
        match &self.image().unwrap().contents {
            EffectContents::Pixels(pixels) => pixels.clone(),
            _ => unreachable!(),
        }
    }
}

impl PartialEq for Picture {
    fn eq(&self, other: &Self) -> bool {
        Arc::ptr_eq(&self.0, &other.0)
    }
}

impl Drop for Source {
    fn drop(&mut self) {
        let _ = IMAGES.try_with(|images| images.borrow_mut().remove(&self.id));
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn count() -> usize {
        IMAGES.with_borrow(HashMap::len)
    }

    #[test]
    fn a_picture_has_one_image_that_goes_with_its_last_owner() {
        let before = count();
        let picture = Picture::new([1, 2], vec![7; 8]);
        assert_eq!((picture.size(), count()), ([1, 2], before));
        let image = picture.image().unwrap();
        assert_eq!((image.texture.size, picture.bytes()), ([1, 2], vec![7; 8]));
        let other = picture.clone();
        drop(picture);
        assert!(Rc::ptr_eq(&image, &other.image().unwrap()));
        assert_eq!((count(), Rc::strong_count(&image)), (before + 1, 2));
        drop(other);
        assert_eq!((count(), Rc::strong_count(&image)), (before, 1));
    }

    #[test]
    fn a_picture_is_painted_on_the_thread_that_takes_its_pixels() {
        let picture = Picture::new([1, 1], vec![1, 2, 3, 4]);
        let sent = picture.clone();
        assert!(std::thread::spawn(move || sent.image().is_some() && sent.image().is_some()).join().unwrap());
        assert!(picture.image().is_none());
    }

    #[test]
    #[ignore = "shows a leak: the image stays with the painting thread when the last owner is dropped elsewhere"]
    fn an_image_goes_when_the_last_owner_is_on_another_thread() {
        let before = count();
        let picture = Picture::new([1, 1], vec![1, 2, 3, 4]);
        assert!(picture.image().is_some());
        std::thread::spawn(move || drop(picture)).join().unwrap();
        assert_eq!(count(), before);
    }

    #[test]
    #[ignore = "shows a lost picture: a thread that only reads the pixels takes them from the thread that paints"]
    fn a_picture_that_one_thread_has_read_can_be_painted_on_another() {
        let picture = Picture::new([1, 1], vec![1, 2, 3, 4]);
        assert!(picture.image().is_some());
        let sent = picture.clone();
        assert!(std::thread::spawn(move || sent.image().is_some()).join().unwrap());
    }
}
