// This file only displays. All the maths is in model/src, called through `rust`.
// Values from Rust that may pass 32 bits arrive as BigInt.

const $ = (id) => document.getElementById(id);
let rust, Q, MAX_PRODUCT, MAX_X, M, Q_NEG_INV, R2, FOLDS;
let x = 5000000;

// Commas only from 10,000 up, so 3329 always looks the same.
const dec = (v) => (v < 10000 ? String(v) : v.toLocaleString("en-US"));

// Binary, padded to the wire width, in groups of four from the right.
// The lowest `cut` bits are greyed out because the next step shifts them away.
function bin(v, width, cut = 0) {
  const digits = v.toString(2).padStart(width, "0");
  let html = "";
  for (let i = 0; i < width; i++) {
    const left = width - i; // digits still to print, including this one
    if (i > 0 && left % 4 === 0) html += " ";
    html += left <= cut ? `<span class="gone">${digits[i]}</span>` : digits[i];
  }
  return html;
}

function step(what, value, width, cut) {
  return `<div class="step"><div class="what">${what}</div>
    <div class="dec">${dec(value)}</div><div class="bin">${bin(value, width, cut)}</div></div>`;
}

// get(10) = before, get(11) = was Q subtracted, get(12) = after
function correction(get) {
  const before = get(10), after = get(12);
  if (get(11) === 1n) {
    return `<div class="fix on"><div class="what">Correction: ${dec(before)} is not below ${Q}, subtract once</div>
      <div class="dec">${dec(before)} &minus; ${Q} = ${dec(after)}</div><div class="bin">${bin(after, 12)}</div></div>`;
  }
  return `<div class="fix"><div class="what">No correction: ${dec(before)} is already below ${Q}</div>
    <div class="dec">${dec(after)}</div><div class="bin">${bin(after, 12)}</div></div>`;
}

const final = (v) => `<p class="final">x mod ${Q} = <b>${dec(v)}</b></p>`;
const method = (title, idea, body) =>
  `<section class="method"><h2>${title}</h2><p class="idea">${idea}</p>${body}</section>`;

function baseline() {
  const get = (s) => rust.ui_baseline(x, s);
  return method("1. Plain %", "Divide, multiply back, subtract. The divider is the expensive part.",
    step(`quotient = x ÷ ${Q}, rounded down`, get(0), 13) +
    step(`quotient × ${Q}`, get(1), 24) +
    step("x − that", get(2), 12) +
    final(get(2)));
}

function barrett() {
  const get = (s) => rust.ui_barrett(x, s);
  return method("2. Barrett", `Swap the division for a multiply by ${M}, which is 2<sup>24</sup> ÷ ${Q} rounded down.`,
    step(`x × ${M}`, get(0), 37, 24) +
    step("drop the low 24 bits: quotient estimate", get(1), 13) +
    step(`estimate × ${Q}`, get(2), 24) +
    step("x − that", get(10), 13) +
    correction(get) +
    final(get(12)));
}

function montgomeryPass(pass, inputLabel, width) {
  const get = (s) => rust.ui_montgomery(x, pass, s);
  return step(inputLabel, get(0), width) +
    step("its low 16 bits", get(1), 16) +
    step(`m = low × ${Q_NEG_INV}, keep 16 bits`, get(2), 16) +
    step(`m × ${Q}`, get(3), 28) +
    step("add them: the low 16 bits become zero", get(4), 28, 16) +
    step("drop those 16 zeros", get(10), 13) +
    correction(get);
}

function montgomery() {
  const first = rust.ui_montgomery(x, 1, 12);
  return method("3. Montgomery", "Add a multiple of 3329 that clears the low 16 bits, then drop them.",
    `<div class="part">Pass 1</div>` +
    montgomeryPass(1, "x", 24) +
    `<p class="trap">${dec(first)} is <b>x ÷ 2<sup>16</sup></b> mod ${Q}.
       Dropping 16 bits left that extra factor behind, so this is not the answer yet. Pass 2 removes it.</p>` +
    `<div class="part">Pass 2</div>` +
    montgomeryPass(2, `${dec(first)} × ${R2}, where ${R2} = 2<sup>32</sup> mod ${Q}`, 23) +
    final(rust.ui_montgomery(x, 2, 12)));
}

function fold() {
  const widths = [22, 20, 17, 15, 14, 13]; // from the size bounds in docs/notes.md
  let body = "";
  for (let n = 0; n < FOLDS; n++) {
    const high = rust.ui_fold(x, n, 0), low = rust.ui_fold(x, n, 1);
    body += step(`fold ${n + 1}: high = ${dec(high)}, low = ${dec(low)}`, rust.ui_fold(x, n, 2), widths[n]);
  }
  const get = (s) => rust.ui_fold(x, 0, s);
  return method("4. Shift and add",
    `2<sup>12</sup> leaves remainder 767 = 512 + 256 − 1. Each fold replaces the value with
     (high&nbsp;&lt;&lt;&nbsp;9) + (high&nbsp;&lt;&lt;&nbsp;8) − high + low.`,
    body + correction(get) + final(get(12)));
}

function show(newX) {
  x = Math.min(MAX_X, Math.max(0, newX));
  $("slider").value = x;
  for (const b of $("bits").querySelectorAll("button")) {
    const on = (x >> b.dataset.bit) & 1;
    b.setAttribute("aria-pressed", on === 1);
    b.firstChild.data = on;
  }
  $("note").className = "";
  $("note").textContent = x > MAX_PRODUCT
    ? `Above ${dec(MAX_PRODUCT)}, the largest product ML-KEM can produce, but still a 24-bit input every method here accepts.`
    : "";
  $("sheet").innerHTML = baseline() + barrett() + montgomery() + fold();

  const results = [rust.ui_baseline(x, 2), rust.ui_barrett(x, 12), rust.ui_montgomery(x, 2, 12), rust.ui_fold(x, 0, 12)];
  const agree = results.every((r) => r === results[0]);
  $("answer").innerHTML = agree
    ? `All four give <b>${dec(x)} mod ${Q} = ${dec(results[0])}</b>`
    : `The methods disagree: ${results.join(", ")}. That is a bug in the model.`;
}

function setX(newX) {
  show(newX);
  $("x").value = dec(x);
}

function buildBits() {
  let html = "";
  for (let bit = 23; bit >= 0; bit--) {
    if (bit % 4 === 3) html += `<span class="nibble">`;
    html += `<button type="button" data-bit="${bit}" aria-label="bit ${bit}" tabindex="${bit === 23 ? 0 : -1}">0<small>${bit}</small></button>`;
    if (bit % 4 === 0) html += "</span>";
  }
  $("bits").innerHTML = html;
  // Flip the clicked bit. The arrow keys move between bits, so Tab passes the whole row.
  $("bits").addEventListener("click", (e) => {
    const b = e.target.closest("button");
    if (b) setX(x ^ (1 << b.dataset.bit));
  });
  $("bits").addEventListener("keydown", (e) => {
    const move = { ArrowLeft: 1, ArrowRight: -1 }[e.key];
    if (!move) return;
    const next = $("bits").querySelector(`[data-bit="${Number(e.target.dataset.bit) + move}"]`);
    if (!next) return;
    e.target.tabIndex = -1;
    next.tabIndex = 0;
    next.focus();
    e.preventDefault();
  });
}

function start(exports) {
  rust = exports;
  [Q, MAX_PRODUCT, MAX_X, M, Q_NEG_INV, R2, FOLDS] = [0, 1, 2, 3, 4, 5, 6].map((id) => rust.ui_const(id));
  $("slider").max = MAX_X;
  buildBits();
  $("slider").addEventListener("input", (e) => setX(Number(e.target.value)));
  $("x").addEventListener("input", (e) => {
    const text = e.target.value.replace(/[, ]/g, "");
    if (/^\d+$/.test(text) && Number(text) <= MAX_X) return show(Number(text));
    $("note").className = "bad";
    $("note").textContent = `Type a whole number from 0 to ${dec(MAX_X)}. Still showing ${dec(x)}.`;
  });
  $("x").addEventListener("change", () => setX(x));
  for (const b of document.querySelectorAll("[data-add]")) b.addEventListener("click", () => setX(x + Number(b.dataset.add)));
  for (const b of document.querySelectorAll("[data-x]")) b.addEventListener("click", () => setX(Number(b.dataset.x)));
  // index.html#11075583 opens with that value
  const wanted = Number(location.hash.slice(1));
  setX(Number.isInteger(wanted) && wanted > 0 ? wanted : x);
}

if (typeof MODEL_WASM === "undefined") {
  $("answer").textContent = "model.js is missing. In the model folder, run: cargo run --bin build_ui";
} else {
  const bytes = Uint8Array.from(atob(MODEL_WASM), (c) => c.charCodeAt(0));
  WebAssembly.instantiate(bytes).then(({ instance }) => start(instance.exports));
}
