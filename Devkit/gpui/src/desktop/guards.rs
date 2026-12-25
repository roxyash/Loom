use std::sync::LazyLock;

static OFF: LazyLock<u32> = LazyLock::new(|| std::env::var("LOOM_GUARD").ok().and_then(|number| number.parse().ok()).unwrap_or(0));

pub fn is_off(number: u32) -> bool {
    *OFF == number
}

pub fn on(number: u32, holds: bool) -> bool {
    holds || is_off(number)
}
