//! Stage 5: turns the raw synthesis and timing reports into the results tables.
//! Run from model/ after syn/run.sh: cargo run --bin table
//!
//! Reads  build/syn/{recoded,plain_mul}/{fast,small}/  (*.stat, sta_tt.txt, sta_ss.txt)
//! Writes results/stage5_sweep.csv, stage5_table.md and stage5_chosen.txt, and ui/results.js

use std::fmt::Write; // lets write!() append to a String
use std::fs;

const METHODS: [&str; 5] =
    ["Plain %", "Barrett", "Montgomery, two passes", "Shift and add", "Montgomery, one pass *"];

/// One netlist: one design synthesized for one clock target.
#[derive(Clone, Debug)]
struct Run {
    style: String,  // recoded or plain_mul
    recipe: String, // fast or small
    method: usize,
    pipe: usize,
    target_ps: u32,
    area: f64,      // square micrometres of cells
    period_tt: f64, // shortest clock period that works, ns
    period_ss: f64,
}

/// Reads "RESULT method pipe target slack" lines. The shortest working period is the
/// target minus the slack: 2 ns of target with 0.5 ns to spare works at 1.5 ns.
fn read_sta(path: &str) -> Vec<(usize, usize, u32, f64)> {
    let text = fs::read_to_string(path).unwrap_or_else(|e| panic!("{path}: {e}"));
    text.lines()
        .filter_map(|line| line.strip_prefix("RESULT "))
        .map(|rest| {
            let f: Vec<&str> = rest.split_whitespace().collect();
            let target: u32 = f[2].parse().unwrap();
            let slack: f64 = f[3].parse().unwrap();
            (f[0].parse().unwrap(), f[1].parse().unwrap(), target, target as f64 / 1000.0 - slack)
        })
        .collect()
}

fn read_area(path: &str) -> f64 {
    let text = fs::read_to_string(path).unwrap_or_else(|e| panic!("{path}: {e}"));
    let line = text.lines().find(|l| l.contains("Chip area for")).expect("no area line");
    line.rsplit(':').next().unwrap().trim().parse().unwrap()
}

fn load(style: &str, recipe: &str) -> Vec<Run> {
    let dir = format!("../build/syn/{style}/{recipe}");
    let tt = read_sta(&format!("{dir}/sta_tt.txt"));
    let ss = read_sta(&format!("{dir}/sta_ss.txt"));
    assert_eq!(tt.len(), ss.len());
    tt.iter()
        .zip(&ss)
        .map(|(t, s)| {
            assert_eq!((t.0, t.1, t.2), (s.0, s.1, s.2), "corner reports out of step");
            Run {
                style: style.to_string(),
                recipe: recipe.to_string(),
                method: t.0,
                pipe: t.1,
                target_ps: t.2,
                area: read_area(&format!("{dir}/m{}_p{}_t{}.stat", t.0, t.1, t.2)),
                period_tt: t.3,
                period_ss: s.3,
            }
        })
        .collect()
}

/// The run with the smallest `key`. f64 has no total order because of NaN, so Rust makes
/// you choose one: total_cmp. Ties go to the faster run, then to the smaller one.
fn best<'a>(runs: impl Iterator<Item = &'a Run>, key: fn(&Run) -> f64) -> Option<&'a Run> {
    runs.min_by(|a, b| {
        key(a).total_cmp(&key(b))
            .then(a.period_tt.total_cmp(&b.period_tt))
            .then(a.area.total_cmp(&b.area))
    })
}

fn main() {
    let mut runs = Vec::new();
    for style in ["recoded", "plain_mul"] {
        for recipe in ["fast", "small"] {
            let loaded = load(style, recipe);
            // This went wrong once: the clock target never reached the tool, and every
            // target gave the same netlist. Refuse to make a table out of that.
            let barrett: Vec<_> = loaded.iter().filter(|r| r.method == 1 && r.pipe == 3).collect();
            assert!(barrett.iter().any(|r| r.area != barrett[0].area), "the clock target has no effect");
            runs.extend(loaded);
        }
    }

    let mut csv = String::from("style,recipe,method,pipe,target_ps,area_um2,period_tt_ns,period_ss_ns\n");
    for r in &runs {
        writeln!(csv, "{},{},{},{},{},{:.1},{:.3},{:.3}",
            r.style, r.recipe, r.method, r.pipe, r.target_ps, r.area, r.period_tt, r.period_ss).unwrap();
    }
    fs::write("../results/stage5_sweep.csv", csv).unwrap();

    let mut md = String::from(
        "| Method | Stages | Fastest clock, tt (MHz) | same netlist, ss (MHz) | its area (µm²) | Smallest area (µm²) | its clock, tt (MHz) | Smallest area that reaches 200 MHz, tt (µm²) |\n|---|---|---|---|---|---|---|---|\n");
    let of = |style: &'static str, m: usize, p: usize| {
        runs.iter().filter(move |r| r.style == style && r.method == m && r.pipe == p)
    };
    let mhz = |ns: f64| 1000.0 / ns;
    // The netlists behind the table, for syn/check_netlists.sh to test.
    let mut chosen = String::new();
    let file = |r: &Run| format!("{}/{}/m{}_p{}_t{}", r.style, r.recipe, r.method, r.pipe, r.target_ps);
    for m in 0..5 {
        for p in 1..=3 {
            let fast = best(of("recoded", m, p), |r| r.period_tt).unwrap();
            let small = best(of("recoded", m, p), |r| r.area).unwrap();
            writeln!(chosen, "{} {}", file(fast), file(small)).unwrap();
            let at200 = best(of("recoded", m, p).filter(|r| r.period_tt <= 5.0), |r| r.area)
                .map_or("cannot".to_string(), |r| format!("{:.0}", r.area));
            writeln!(md, "| {} | {p} | {:.0} | {:.0} | {:.0} | {:.0} | {:.0} | {at200} |",
                METHODS[m], mhz(fast.period_tt), mhz(fast.period_ss), fast.area, small.area, mhz(small.period_tt)).unwrap();
        }
    }
    md.push_str("\nWhat recoding the constant multiplies saved (plain `*` against shifts and adds):\n\n| Method | Stages | Fastest tt, `*` (MHz) | recoded (MHz) | Smallest area, `*` (µm²) | recoded (µm²) |\n|---|---|---|---|---|---|\n");
    for m in [1, 2, 4] {
        for p in 1..=3 {
            let v = |style, key: fn(&Run) -> f64| key(best(of(style, m, p), key).unwrap());
            writeln!(md, "| {} | {p} | {:.0} | {:.0} | {:.0} | {:.0} |", METHODS[m],
                mhz(v("plain_mul", |r| r.period_tt)), mhz(v("recoded", |r| r.period_tt)),
                v("plain_mul", |r| r.area), v("recoded", |r| r.area)).unwrap();
        }
    }
    fs::write("../results/stage5_table.md", &md).unwrap();
    fs::write("../results/stage5_chosen.txt", chosen).unwrap();

    let mut js = String::from("// Written by model/src/bin/table.rs from the raw reports. Do not edit.\n// [method, pipe, clock target ps, area um2, shortest period tt ns, shortest period ss ns]\nconst SWEEP_RESULTS = [\n");
    for r in runs.iter().filter(|r| r.style == "recoded") {
        writeln!(js, "[{},{},{},{:.0},{:.3},{:.3}],", r.method, r.pipe, r.target_ps, r.area, r.period_tt, r.period_ss).unwrap();
    }
    js.push_str("];\n");
    fs::write("../ui/results.js", js).unwrap();
    println!("{md}");
}
