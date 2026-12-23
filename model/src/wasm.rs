//! Functions the web page can call. Only plain numbers cross the boundary, so the page
//! asks for one value at a time by its step number.
//! `extern "C"` and `no_mangle` do the same job as extern "C" in C++: they keep the
//! plain function name so JavaScript can find it.

use crate::{Correction, MAX_PRODUCT, MAX_X, Q, barrett, baseline, fold, montgomery, survey};

#[unsafe(no_mangle)]
pub extern "C" fn ui_const(id: u32) -> u32 {
    match id {
        0 => Q,
        1 => MAX_PRODUCT,
        2 => MAX_X,
        3 => barrett::M,
        4 => montgomery::Q_NEG_INV,
        5 => montgomery::R_SQUARED,
        6 => fold::FOLDS as u32,
        _ => panic!("no constant {id}"),
    }
}

/// Steps 0 = before, 1 = was 3329 subtracted (0 or 1), 2 = after.
fn correction(c: Correction, step: u32) -> u64 {
    match step {
        0 => c.before as u64,
        1 => c.applied as u64,
        2 => c.after as u64,
        _ => panic!("no correction step {step}"),
    }
}

#[unsafe(no_mangle)]
pub extern "C" fn ui_baseline(x: u32, step: u32) -> u64 {
    let r = baseline::reduce(x);
    match step {
        0 => r.quotient as u64,
        1 => r.product as u64,
        2 => r.result as u64,
        _ => panic!("no baseline step {step}"),
    }
}

/// Steps 10, 11 and 12 are the final correction.
#[unsafe(no_mangle)]
pub extern "C" fn ui_barrett(x: u32, step: u32) -> u64 {
    let r = barrett::reduce(x);
    match step {
        0 => r.product,
        1 => r.quotient as u64,
        2 => r.multiple as u64,
        _ => correction(r.last, step - 10),
    }
}

/// `pass` is 1 or 2.
#[unsafe(no_mangle)]
pub extern "C" fn ui_montgomery(x: u32, pass: u32, step: u32) -> u64 {
    let r = montgomery::reduce(x);
    let p = if pass == 1 { r.first } else { r.second };
    match step {
        0 => p.input as u64,
        1 => p.low as u64,
        2 => p.m as u64,
        3 => p.multiple as u64,
        4 => p.sum as u64,
        _ => correction(p.last, step - 10),
    }
}

/// `n` picks the fold (0 to 5). It is ignored for the final correction.
#[unsafe(no_mangle)]
pub extern "C" fn ui_fold(x: u32, n: u32, step: u32) -> u64 {
    let r = fold::reduce(x);
    let f = r.folds[n as usize];
    match step {
        0 => f.high as u64,
        1 => f.low as u64,
        2 => f.value as u64,
        _ => correction(r.last, step - 10),
    }
}

/// Checks from <= x < to with one method. `what` picks the count to return:
/// 0 = wrong answers, 1 = inputs that needed the final subtraction.
/// `method` is the position in `survey::METHODS`.
#[unsafe(no_mangle)]
pub extern "C" fn ui_check(method: u32, from: u32, to: u32, what: u32) -> u32 {
    let tally = survey::check_range(survey::METHODS[method as usize], from, to);
    match what {
        0 => tally.wrong,
        1 => tally.corrected,
        _ => panic!("no count {what}"),
    }
}
