//! The proved Rattle program (formal/rattle) is a separate piece of code. This test links it to the
//! Rust model: both must give the same answers. The file is written by formal/rattle/run.sh.

use mod3329_model::{MAX_X, barrett::reduce};

/// The same fingerprint as `mix` in formal/rattle/src/main.rt (FNV-1a).
fn mix(print: u64, answer: u32) -> u64 {
    (print ^ answer as u64).wrapping_mul(0x100_0000_01b3)
}

#[test]
fn proved_program_agrees_with_this_model() {
    let (mut chosen, mut all) = (0, 0);
    for line in include_str!("../../formal/rattle/results/answers.txt").lines() {
        let parts: Vec<&str> = line.split(' ').collect();
        match parts[..] {
            ["reduce", x, answer] => {
                let x: u32 = x.parse().unwrap();
                assert_eq!(answer.parse::<u32>().unwrap(), reduce(x).last.after, "x = {x}");
                chosen += 1;
            }
            // One number that depends on the answer for every 24-bit x, in order.
            ["all", count, print] => {
                assert_eq!(count.parse::<u32>().unwrap(), MAX_X + 1);
                let mine = (0..=MAX_X).fold(0xcbf2_9ce4_8422_2325, |p, x| mix(p, reduce(x).last.after));
                assert_eq!(print.parse::<u64>().unwrap(), mine);
                all += 1;
            }
            _ => panic!("unknown line: {line}"),
        }
    }
    assert_eq!((chosen, all), (7, 1));
}
