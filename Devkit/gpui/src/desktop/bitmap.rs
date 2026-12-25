use std::sync::{
    Arc,
    atomic::{AtomicU64, Ordering},
};

static NEXT_ID: AtomicU64 = AtomicU64::new(1);

pub struct Bitmap {
    id: u64,
    pub size: [u32; 2],
    pub pixels: Vec<u8>,
}

impl Bitmap {
    pub fn new(size: [u32; 2], pixels: Vec<u8>) -> Arc<Self> {
        Arc::new(Self { id: NEXT_ID.fetch_add(1, Ordering::Relaxed), size, pixels })
    }

    pub fn key(&self) -> [u32; 2] {
        [self.id as u32, (self.id >> 32) as u32]
    }
}
