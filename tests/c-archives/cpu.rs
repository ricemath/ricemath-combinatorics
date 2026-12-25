//! Say if this processor has an x86-64 level. Usage: `cpu <x86-64-v3|x86-64-v4>`.
//! Exit 0: the level is present. Exit 2: v4 is absent. Exit 1: v3 is absent or the input is wrong.
#[cfg(any(target_arch = "x86", target_arch = "x86_64"))]
fn v3() -> bool {
    use std::arch::is_x86_feature_detected as has;
    has!("avx")
        && has!("avx2")
        && has!("bmi1")
        && has!("bmi2")
        && has!("f16c")
        && has!("fma")
        && has!("lzcnt")
        && has!("movbe")
}

#[cfg(any(target_arch = "x86", target_arch = "x86_64"))]
fn v4() -> bool {
    use std::arch::is_x86_feature_detected as has;
    v3() && has!("avx512f")
        && has!("avx512bw")
        && has!("avx512cd")
        && has!("avx512dq")
        && has!("avx512vl")
}

#[cfg(not(any(target_arch = "x86", target_arch = "x86_64")))]
fn v3() -> bool {
    false
}

#[cfg(not(any(target_arch = "x86", target_arch = "x86_64")))]
fn v4() -> bool {
    false
}

fn main() {
    let level = std::env::args().nth(1).unwrap_or_default();
    let code = match level.as_str() {
        "x86-64-v3" => i32::from(!v3()),
        "x86-64-v4" => {
            if v4() {
                0
            } else if v3() {
                2
            } else {
                1
            }
        }
        _ => 1,
    };
    std::process::exit(code);
}
