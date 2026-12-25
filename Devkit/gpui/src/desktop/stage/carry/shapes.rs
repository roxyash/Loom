use crate::desktop::{media::Draw, stage::{Fill, Shape, rect, replay}};
use gpui::{Bounds, Corners, Pixels, Point};
use std::sync::Arc;

const STEP: f64 = 1. / 256.;

pub(super) type Sides = [f64; 4];

pub(super) fn touches(a: &Sides, b: &Sides, margin: f64) -> bool {
    a[0] - margin <= b[2] && a[2] + margin >= b[0] && a[1] - margin <= b[3] && a[3] + margin >= b[1]
}

pub(super) fn sides(bounds: &Bounds<Pixels>) -> Sides {
    [bounds.left(), bounds.top(), bounds.right(), bounds.bottom()].map(|side| f64::from(f32::from(side)))
}

pub(super) fn area([left, top, right, bottom]: Sides) -> Bounds<Pixels> {
    rect(left as f32, top as f32, (right - left) as f32, (bottom - top) as f32)
}

fn noise(at: f64) -> f64 {
    at.abs().max(1.) * 2e-7
}

fn tidy(length: f64, at: f64) -> f64 {
    let near = (length / STEP).round() * STEP;
    if (near - length).abs() <= noise(at) { near } else { length }
}

fn grows(now: &Sides, then: &Sides) -> bool {
    (0..2).any(|axis| ((now[axis + 2] - now[axis]) - (then[axis + 2] - then[axis])).abs() > 1e-9)
}

pub(super) fn follow(own: &Sides, now: &Sides, then: &Sides) -> Option<Sides> {
    let reach = |side: usize| own[side % 2].abs().max(own[side % 2 + 2].abs());
    let is_tied = |side: usize| (own[side] - now[side]).abs() <= noise(reach(side));
    let grows = grows(now, then);
    (!grows || (0..4).all(is_tied)).then(|| {
        std::array::from_fn(|side| if grows || is_tied(side) { then[side] } else { then[side % 2] + tidy(own[side] - now[side % 2], reach(side)) })
    })
}

fn fits(radii: &Corners<Pixels>, sides: &Sides) -> bool {
    let [a, b, c, d] = [radii.top_left, radii.top_right, radii.bottom_right, radii.bottom_left].map(|radius| f64::from(f32::from(radius)));
    let (width, height) = (sides[2] - sides[0], sides[3] - sides[1]);
    a.max(d) + b.max(c) < width && a.max(b) + c.max(d) < height
}

fn covering(draw: &Draw, bounds: &Sides) -> Option<Bounds<Pixels>> {
    let image = sides(&draw.image);
    let aspect = (image[2] - image[0]) / (image[3] - image[1]);
    let cover = |[left, top, right, bottom]: Sides| {
        let width = (right - left).max((bottom - top) * aspect);
        let (x, y, height) = ((left + right) / 2., (top + bottom) / 2., width / aspect);
        [x - width / 2., y - height / 2., x + width / 2., y + height / 2.]
    };
    let is_cover = cover(sides(&draw.bounds)).iter().zip(&image).all(|(cover, image)| (cover - image).abs() < STEP);
    is_cover.then(|| area(cover(*bounds)))
}

pub(super) fn carried_shape(shape: &Shape, is_photo: bool, now: &Sides, then: &Sides) -> Option<Shape> {
    if now == then {
        return still(shape);
    }
    let to = |bounds: &Bounds<Pixels>| follow(&sides(bounds), now, then);
    let grows = grows(now, then);
    let fits = |radii| !grows || fits(radii, now) && fits(radii, then);
    Some(match shape {
        Shape::Quad(bounds, radii, fill, border, ink) if fits(radii) && (!grows || matches!(fill, Fill::Solid(_))) => {
            Shape::Quad(area(to(bounds)?), *radii, *fill, *border, *ink)
        }
        Shape::Shadow(bounds, radii, shadow) if !grows => Shape::Shadow(area(to(bounds)?), *radii, shadow.clone()),
        Shape::Text(id, line, x, baseline, scale, false, opacity, ink) if !grows => {
            let [x, y] = [(*x, 0), (*baseline, 1)].map(|(at, axis)| (then[axis] + tidy(f64::from(at) - now[axis], f64::from(at))) as f32);
            Shape::Text(*id, *line, x, y, *scale, false, *opacity, *ink)
        }
        Shape::Image(draw) if is_photo && fits(&draw.radii) => {
            let bounds = to(&draw.bounds)?;
            let image = if grows { covering(draw, &bounds)? } else { area(to(&draw.image)?) };
            Shape::Image(Draw { bounds: area(bounds), image, radii: draw.radii, opacity: draw.opacity, data: Arc::clone(&draw.data) })
        }
        _ => return None,
    })
}

fn still(shape: &Shape) -> Option<Shape> {
    replay::moved(shape, Point::default(), |start, _| start)
}
