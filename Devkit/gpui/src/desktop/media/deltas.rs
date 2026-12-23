type Pixel = [u8; 4];

const LANES: usize = 8;
const WINDOW: usize = LANES * 4;
const COLORS: u32 = 0x00ff_ffff;

pub(super) struct Deltas {
    changed: Vec<u8>,
    literals: Vec<u8>,
    is_opaque: bool,
}

impl Deltas {
    pub(super) fn new(pixels: &[Pixel], width: usize, most: usize) -> Option<Self> {
        if width < LANES || pixels.len() < width {
            return None;
        }
        let is_opaque = pixels.iter().fold(255, |sum, pixel| sum & pixel[3]) == 255;
        let size = if is_opaque { 3 } else { 4 };
        let (first, others) = pixels.split_at(width);
        let (groups, tail) = others.as_chunks::<LANES>();
        let start = width * 4;
        let mut changed = Vec::with_capacity(groups.len());
        let mut literals = vec![0; start + most + WINDOW];
        literals[..start].copy_from_slice(first.as_flattened());
        let mut end = start;
        for (group, above) in groups.iter().zip(pixels.as_chunks::<LANES>().0) {
            let differs: [bool; LANES] = std::array::from_fn(|lane| u32::from_le_bytes(group[lane]) != u32::from_le_bytes(above[lane]));
            let mask = differs.iter().enumerate().fold(0, |mask, (lane, &differs)| mask | u8::from(differs) << lane);
            if mask != 0 {
                let room = literals.get_mut(end..end + WINDOW)?;
                let mut at = 0;
                for (pixel, differs) in group.iter().zip(differs) {
                    room[at..at + 4].copy_from_slice(pixel);
                    at += usize::from(differs) * size;
                }
                end += at;
            }
            changed.push(mask);
        }
        let tail = tail.as_flattened();
        literals.get_mut(end..end + tail.len())?.copy_from_slice(tail);
        end += tail.len();
        literals.get_mut(end..end + WINDOW)?.fill(0);
        literals.truncate(end + WINDOW);
        literals.shrink_to_fit();
        (literals.len() + changed.len() <= most).then_some(Self { changed, literals, is_opaque })
    }

    pub(super) fn pixels(&self, width: usize, count: usize) -> Option<Vec<u8>> {
        let row = width * 4;
        let (size, colors, alpha) = if self.is_opaque { (3, COLORS, !COLORS) } else { (4, u32::MAX, 0) };
        let mut pixels = Vec::with_capacity(count * 4);
        let (first, mut rest) = self.literals.split_at_checked(row)?;
        pixels.extend_from_slice(first);
        let whole_row = width / LANES;
        let mut groups = self.changed.as_slice();
        while let Some((&changed, after)) = groups.split_first() {
            let from = pixels.len().checked_sub(row)?;
            if changed == 0 {
                let same = groups.iter().take(whole_row).take_while(|&&changed| changed == 0).count();
                pixels.extend_from_within(from..from + same * WINDOW);
                groups = &groups[same..];
                continue;
            }
            groups = after;
            let mut group: [Pixel; LANES] = *pixels[from..].as_chunks().0.first_chunk()?;
            let window = rest.first_chunk::<WINDOW>()?;
            let mut end = 0;
            for (lane, pixel) in group.iter_mut().enumerate() {
                let differs = usize::from(changed >> lane & 1);
                let literal = window[end..].first_chunk().map_or(0, |bytes| u32::from_le_bytes(*bytes));
                let above = u32::from_le_bytes(*pixel);
                *pixel = (above ^ (above ^ (literal & colors | alpha)) & (differs as u32).wrapping_neg()).to_le_bytes();
                end += differs * size;
            }
            pixels.extend_from_slice(group.as_flattened());
            rest = &rest[end..];
        }
        pixels.extend_from_slice(rest.strip_suffix(&[0; WINDOW])?);
        (pixels.len() == count * 4).then_some(pixels)
    }

    #[cfg(test)]
    pub(super) fn bytes(&self) -> usize {
        self.changed.len() + self.literals.len()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn random(count: usize, spread: u8) -> Vec<Pixel> {
        let mut seed = 7_u32;
        let mut next = || {
            seed = seed.wrapping_mul(1_664_525).wrapping_add(1_013_904_223);
            (seed >> 24) as u8 & spread
        };
        (0..count).map(|_| [next(), next(), next(), next()]).collect()
    }

    fn opaque(count: usize, spread: u8) -> Vec<Pixel> {
        random(count, spread).into_iter().map(|[blue, green, red, _]| [blue, green, red, 255]).collect()
    }

    #[test]
    fn pictures_of_any_size_come_back_unchanged() {
        for width in [8, 9, 15, 16, 17, 31, 64, 178] {
            for height in [1, 2, 3, 7, 40] {
                for spread in [0, 1, 3, 255] {
                    for mut pixels in [random(width * height, spread), opaque(width * height, spread)] {
                        for (index, pixel) in pixels.iter_mut().enumerate() {
                            if index % 11 < 7 {
                                *pixel = [9, 8, 7, 255];
                            }
                        }
                        let packed = Deltas::new(&pixels, width, 1 << 20).unwrap();
                        assert_eq!(packed.pixels(width, pixels.len()).unwrap(), pixels.as_flattened(), "{width}x{height} {spread}");
                        assert!(packed.pixels(width, pixels.len() + 1).is_none());
                    }
                }
            }
        }
    }

    #[test]
    fn opaque_pictures_shrink_and_noise_or_narrow_rows_are_refused() {
        let raw = 128 * 128 * 4;
        assert!(Deltas::new(&opaque(128 * 128, 0), 128, raw / 20).is_some());
        assert!(Deltas::new(&opaque(128 * 128, 255), 128, raw * 7 / 8).is_some());
        assert!(Deltas::new(&random(128 * 128, 255), 128, raw * 7 / 8).is_none());
        assert!(Deltas::new(&opaque(128 * 128, 0), 4, raw).is_none());
    }
}
