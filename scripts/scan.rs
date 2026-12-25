#[inline(never)]
fn new(b: &[u8]) -> bool { let f = |p: &[[u8; 4]]| p.iter().fold(u32::MAX, |a, p| a & u32::from_le_bytes(*p)) >> 24 == 255; b.as_chunks::<4>().0.chunks(1024).all(f) }
#[inline(never)]
fn old(b: &[u8]) -> bool { b.as_chunks::<4>().0.iter().all(|p| p[3] == 255) }
fn main() { let v = std::hint::black_box(vec![255u8; 1280 * 720 * 4]); println!("{} {}", new(&v), old(&v)); }
