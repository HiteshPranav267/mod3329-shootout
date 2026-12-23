//! Stage 5, after layout: reads LibreLane's final metrics and prints one table.
//! Run from model/ after syn/layout/run.sh: cargo run --bin layout_table
//! Writes results/stage5_layout.md and ui/layout_results.js. Violations are listed, never dropped.

use std::fmt::Write;
use std::fs;

const METHODS: [&str; 5] =
    ["Plain %", "Barrett", "Montgomery, two passes", "Shift and add", "Montgomery, one pass *"];

/// Finds "key": number in the JSON text. Enough for this flat file, so no JSON library.
fn metric(json: &str, key: &str) -> f64 {
    let quoted = format!("\"{key}\":");
    let start = json.find(&quoted).unwrap_or_else(|| panic!("no metric {key}")) + quoted.len();
    let rest = &json[start..];
    let end = rest.find([',', '}']).unwrap();
    rest[..end].trim().parse().unwrap_or_else(|_| panic!("{key} is not a number"))
}

fn main() {
    let mut md = String::from("| Method | Stages | Clock target (ns) | Fastest clock, tt (MHz) | same, ss (MHz) | Cell area (µm²) | Route, Magic, KLayout DRC errors | LVS errors | Hold violations | Max slew / cap violations |\n|---|---|---|---|---|---|---|---|---|---|\n");
    let mut js = String::from("// Written by model/src/bin/layout_table.rs. Same columns as SWEEP_RESULTS.\nconst LAYOUT_RESULTS = [\n");
    for m in 0..5 {
        for p in 1..=3 {
            let path = format!("../results/stage5_layout/m{m}_p{p}.json");
            // `let ... else` leaves early when the pattern does not match.
            let Ok(json) = fs::read_to_string(&path) else {
                writeln!(md, "| {} | {p} | not finished | | | | | | | |", METHODS[m]).unwrap();
                continue;
            };
            let config = fs::read_to_string(format!("../build/layout/m{m}_p{p}/config.json")).unwrap();
            let target = metric(&config, "CLOCK_PERIOD");
            let get = |key: &str| metric(&json, key);
            // Shortest period = target minus slack, with wires, clock tree and 0.25 ns margin.
            let period = |corner: &str| target - get(&format!("timing__setup__ws__corner:nom_{corner}"));
            let (tt, ss) = (period("tt_025C_1v80"), period("ss_100C_1v60"));
            let area = get("design__instance__area__stdcell");
            writeln!(js, "[{m},{p},{:.0},{area:.0},{tt:.3},{ss:.3}],", target * 1000.0).unwrap();
            writeln!(md, "| {} | {p} | {target} | {:.0} | {:.0} | {:.0} | {}, {}, {} | {} | {} | {} / {} |",
                METHODS[m], 1000.0 / tt, 1000.0 / ss, area,
                get("route__drc_errors"), get("magic__drc_error__count"), get("klayout__drc_error__count"),
                get("design__lvs_error__count"), get("timing__hold_vio__count"),
                get("design__max_slew_violation__count"), get("design__max_cap_violation__count")).unwrap();
        }
    }
    js.push_str("];\n");
    fs::write("../ui/layout_results.js", js).unwrap();
    fs::write("../results/stage5_layout.md", &md).unwrap();
    println!("{md}");
}
