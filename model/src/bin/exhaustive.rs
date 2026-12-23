//! Stage 2: checks every x from 0 to 3328 * 3328 for every method.
//! Run from model/: cargo run --release --bin exhaustive

use mod3329_model::survey::{METHODS, Tally, Widest, check_range, widest_in_range};
use mod3329_model::MAX_PRODUCT;
use std::thread;

const THREADS: u32 = 4;

fn main() {
    let total = MAX_PRODUCT + 1; // 0 counts too
    // Edges of 4 pieces that together cover 0..total with no gap and no overlap.
    let edge = |i: u32| (total as u64 * i as u64 / THREADS as u64) as u32;

    // `scope` waits for every thread before it returns, so threads may borrow local
    // variables safely. In C++ you would have to remember to join() each std::thread.
    let results: Vec<([Tally; 6], Widest)> = thread::scope(|s| {
        let handles: Vec<_> = (0..THREADS)
            .map(|i| {
                s.spawn(move || {
                    let (from, to) = (edge(i), edge(i + 1));
                    (METHODS.map(|m| check_range(m, from, to)), widest_in_range(from, to))
                })
            })
            .collect();
        handles.into_iter().map(|h| h.join().expect("a checking thread stopped")).collect()
    });

    println!("every x from 0 to {MAX_PRODUCT}\n");
    println!("{:<20}{:>12}{:>8}{:>12}{:>16}", "method", "inputs", "wrong", "corrected", "largest before");
    let mut all_good = true;
    for (i, m) in METHODS.iter().enumerate() {
        let t = results.iter().fold(Tally::default(), |sum, r| sum.merge(r.0[i]));
        println!("{:<20}{:>12}{:>8}{:>12}{:>16}", format!("{m:?}"), t.inputs, t.wrong, t.corrected, t.largest_before);
        all_good &= t.wrong == 0 && t.inputs == total;
    }

    let w = results.iter().fold(Widest::default(), |sum, r| sum.merge(r.1));
    println!("\nlargest value on each internal wire, and the bits it needs");
    let show = |name: &str, v: u64| println!("{name:<24}{v:>16}{:>5}", 64 - v.leading_zeros());
    show("barrett product", w.barrett_product);
    show("barrett quotient", w.barrett_quotient as u64);
    show("montgomery m * q", w.montgomery_multiple as u64);
    show("montgomery sum", w.montgomery_sum as u64);
    show("montgomery scaled", w.montgomery_scaled as u64);
    for (i, v) in w.folds.iter().enumerate() {
        show(&format!("fold {}", i + 1), *v as u64);
    }

    if !all_good {
        println!("\nFAILED");
        std::process::exit(1);
    }
    println!("\nall correct");
}
