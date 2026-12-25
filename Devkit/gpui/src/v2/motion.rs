use super::{
    frame::{wide, word},
    list::{List, Run},
};
use anyhow::{Result, ensure};
use std::rc::Rc;

pub(super) struct Motion {
    paces: usize,
    patches: Vec<Patch>,
    steps: Vec<f64>,
    still: Vec<Run>,
}

struct Patch {
    at: usize,
    item: usize,
    base: f64,
}

fn double(bytes: &[u8], i: usize) -> f64 {
    f64::from_bits(wide(bytes, i))
}

impl Motion {
    pub const LIMIT: usize = 16;

    pub fn read(p: &[u8], list: &List) -> Result<Self> {
        ensure!(p.len() >= 8, "invalid motion");
        let (count, paces) = (word(p, 0) as usize, word(p, 4) as usize);
        ensure!((1..=Self::LIMIT).contains(&paces), "invalid pace count");
        let size = 16 + 8 * paces;
        ensure!(p.len() - 8 == count * size, "invalid motion");
        let mut motion = Self {
            paces,
            patches: Vec::with_capacity(count),
            steps: Vec::with_capacity(count * paces),
            still: Vec::new(),
        };
        let (mut item, mut next) = (0, 0);
        for raw in p[8..].chunks_exact(size) {
            let at = (wide(raw, 0) as usize).saturating_mul(4);
            while item < list.items.len() && list.items[item].payload().end <= at {
                item += 1;
            }
            ensure!(
                item < list.items.len()
                    && at >= list.items[item].payload().start
                    && motion.patches.last().is_none_or(|last| last.at < at),
                "invalid moving value"
            );
            motion.stand(next, item);
            next = item + 1;
            motion.patches.push(Patch {
                at,
                item,
                base: double(raw, 8),
            });
            motion.steps.extend((0..paces).map(|n| double(raw, 16 + 8 * n)));
        }
        motion.stand(next, list.items.len());
        Ok(motion)
    }

    fn stand(&mut self, from: usize, to: usize) {
        if to > from {
            self.still.push(Run {
                old: from,
                new: from,
                count: to - from,
            });
        }
    }

    pub fn apply(self: Rc<Self>, p: &[u8], from: &List, next: &mut List) -> Result<Vec<Run>> {
        ensure!(
            p.len() == 8 * self.paces && next.items.is_empty(),
            "invalid paces"
        );
        next.keep(from, 0, from.items.len())?;
        let mut paces = [0.; Self::LIMIT];
        for (n, pace) in paces[..self.paces].iter_mut().enumerate() {
            *pace = double(p, 8 * n);
        }
        for (patch, steps) in self.patches.iter().zip(self.steps.chunks_exact(self.paces)) {
            let value = steps
                .iter()
                .zip(&paces)
                .fold(patch.base, |value, (step, pace)| value + step * pace);
            next.replace(patch.item, patch.at, value as f32)?;
        }
        let still = self.still.clone();
        next.motion = Some(self);
        Ok(still)
    }
}
