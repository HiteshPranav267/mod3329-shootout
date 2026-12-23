// Replays register values recorded from the RTL (ui/rtl_trace.js, written by tb/record.sh).
// Each line: [design, clock, in_valid, x, valid bits, x_q, a, b, c, d, r]
// design = METHOD * 3 + PIPE - 1. The columns a to d are the registers at the cuts.

const COLUMN = { a: 6, b: 7, c: 8, d: 9 };

// For each METHOD and PIPE: the logic between registers, and what each cut register holds.
const PIPELINES = [
  { // plain %
    1: { logic: ["x % 3329"], cuts: [] },
    2: { logic: ["x % 3329", "nothing"], cuts: [{ remainder: "a" }] },
    3: { logic: ["x % 3329", "nothing", "nothing"], cuts: [{ remainder: "a" }, { remainder: "b" }] },
  },
  { // Barrett
    1: { logic: ["× 5039, × 3329, subtract, correct"], cuts: [] },
    2: { logic: ["× 5039", "× 3329, subtract, correct"], cuts: [{ "quotient estimate": "a", "x, low 13 bits": "b" }] },
    3: { logic: ["× 5039", "× 3329, subtract", "correct"],
         cuts: [{ "quotient estimate": "a", "x, low 13 bits": "b" }, { "x − estimate × 3329": "c" }] },
  },
  { // Montgomery, two passes
    1: { logic: ["pass 1, × 1353, pass 2, correct"], cuts: [] },
    2: { logic: ["pass 1", "× 1353, pass 2, correct"], cuts: [{ "x ÷ 2¹⁶, not corrected": "a" }] },
    3: { logic: ["pass 1", "× 1353, × 3327", "× 3329, add, correct"],
         cuts: [{ "x ÷ 2¹⁶, not corrected": "a" }, { m: "b", "scaled, top 7 bits": "c", "low bits not all zero": "d" }] },
  },
  { // shift and add
    1: { logic: ["5 folds, correct"], cuts: [] },
    2: { logic: ["folds 1 to 3", "folds 4 and 5, correct"], cuts: [{ "after fold 3": "b" }] },
    3: { logic: ["folds 1 and 2", "folds 3 and 4", "fold 5, correct"], cuts: [{ "after fold 2": "a" }, { "after fold 4": "c" }] },
  },
  { // Montgomery, one pass
    1: { logic: ["× 3327, × 3329, add, correct"], cuts: [] },
    2: { logic: ["× 3327", "× 3329, add, correct"], cuts: [{ m: "a", "x, top 8 bits": "b", "low bits not all zero": "c" }] },
    3: { logic: ["× 3327", "× 3329, add", "correct"],
         cuts: [{ m: "a", "x, top 8 bits": "b", "low bits not all zero": "c" }, { "before correction": "d" }] },
  },
];

let clockNow = 1;

function drawPipeline() {
  const method = Number($("design").value), pipe = Number($("pipe").value);
  const lines = RTL_TRACE.filter((t) => t[0] === method * 3 + pipe - 1);
  const now = lines[clockNow - 1];
  const { logic, cuts } = PIPELINES[method][pipe];

  // Register 0 took its x on this clock, register 1 one clock ago, and so on.
  const register = (i, title, values) => {
    const valid = (now[4] >> i) & 1;
    const owner = lines[clockNow - 1 - i];
    const body = Object.entries(values).map(([name, v]) => `<dt>${name}</dt><dd>${valid ? dec(v) : "–"}</dd>`).join("");
    return `<div class="reg ${valid ? "" : "empty"}"><h3>${title}</h3><dl>${body}</dl>
      <p class="owner">${valid ? "from x = " + dec(owner[3]) : "nothing valid here"}</p></div>`;
  };

  let html = register(0, "Input register", { x: now[5] });
  logic.forEach((what, i) => {
    html += `<div class="logic">${what}</div>`;
    if (i < cuts.length) {
      const values = Object.fromEntries(Object.entries(cuts[i]).map(([name, col]) => [name, now[COLUMN[col]]]));
      html += register(i + 1, `Cut ${i + 1}`, values);
    } else {
      html += register(i + 1, "Output register", { [method === 4 ? "x ÷ 2¹⁶ mod 3329" : "x mod 3329"]: now[10] });
    }
  });
  $("pipeline").innerHTML = html;
  $("clock-count").textContent = `Clock ${clockNow} of ${lines.length}`;
  $("back").disabled = clockNow === 1;
  $("next").disabled = clockNow === lines.length;
}

$("design").addEventListener("change", drawPipeline);
$("pipe").addEventListener("change", drawPipeline);
$("back").addEventListener("click", () => { clockNow--; drawPipeline(); });
$("next").addEventListener("click", () => { clockNow++; drawPipeline(); });
drawPipeline();
