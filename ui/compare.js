// Compares the designs. SWEEP_RESULTS (ui/results.js) comes from Yosys and OpenSTA runs,
// LAYOUT_RESULTS (ui/layout_results.js) from finished LibreLane layouts, see syn/. Each line:
// [method, pipe, clock target ps, area um2, shortest period tt ns, shortest period ss ns]

const LINES = [
  { name: "Plain %", color: "#4d5b63", dash: "" },
  { name: "Barrett", color: "#b3201d", dash: "" },
  { name: "Montgomery, two passes", color: "#17264a", dash: "" },
  { name: "Shift and add", color: "#2f7a3c", dash: "" },
  { name: "Montgomery, one pass *", color: "#17264a", dash: "5 4" },
];
const CHART = { w: 760, h: 340, left: 52, right: 190, top: 12, bottom: 40 };

// Smallest area of a method that still reaches `mhz`, or null. pipe = 0 means any depth.
function smallest(method, pipe, mhz, corner) {
  let best = null;
  for (const r of $("stage").value === "layout" ? LAYOUT_RESULTS : SWEEP_RESULTS) {
    if (r[0] !== method || (pipe && r[1] !== pipe) || r[corner] > 1000 / mhz) continue;
    if (best === null || r[3] < best) best = r[3];
  }
  return best;
}

function drawCompare() {
  const mhz = Number($("mhz").value), corner = Number($("corner").value);
  $("mhz-out").textContent = `${mhz} MHz, a clock period of ${(1000 / mhz).toFixed(2)} ns`;

  // table
  const cells = LINES.map((_, m) => [1, 2, 3].map((p) => smallest(m, p, mhz, corner)));
  const exact = cells.slice(0, 4).flat().filter((a) => a !== null);
  const winner = exact.length ? Math.min(...exact) : null;
  $("compare-table").innerHTML = "<tr><th>Smallest area, µm²</th><th>1 stage</th><th>2 stages</th><th>3 stages</th></tr>" +
    cells.map((row, m) => `<tr><td>${LINES[m].name}</td>${row.map((a) =>
      a === null ? `<td class="slow">too slow</td>` : `<td${m < 4 && a === winner ? ' class="win"' : ""}>${dec(a)}</td>`).join("")}</tr>`).join("");
  const at = cells.slice(0, 4).findIndex((row) => row.includes(winner));
  $("compare-answer").textContent = winner === null
    ? "None of the four can run this fast."
    : `Smallest that gives x mod 3329: ${LINES[at].name}, ${cells[at].indexOf(winner) + 1} stage${cells[at].indexOf(winner) ? "s" : ""}, ${dec(winner)} µm².`;

  // chart: for each method, the smallest area at every clock speed
  const { w, h, left, right, top, bottom } = CHART;
  const maxMhz = Number($("mhz").max), maxArea = 12000;
  const X = (f) => left + (w - left - right) * f / maxMhz;
  const Y = (a) => h - bottom - (h - top - bottom) * a / maxArea;
  let svg = "";
  for (let a = 0; a <= maxArea; a += 2000) {
    svg += `<line x1="${left}" x2="${w - right}" y1="${Y(a)}" y2="${Y(a)}" stroke="#cfddbb"/><text x="${left - 6}" y="${Y(a) + 4}" text-anchor="end">${a}</text>`;
  }
  for (let f = 0; f <= maxMhz; f += 50) svg += `<text x="${X(f)}" y="${h - bottom + 18}" text-anchor="middle">${f}</text>`;
  svg += `<text x="${X(maxMhz / 2)}" y="${h - 4}" text-anchor="middle">clock needed, MHz</text>`;
  svg += `<line x1="${X(mhz)}" x2="${X(mhz)}" y1="${top}" y2="${h - bottom}" stroke="#17264a" stroke-width="1"/>`;
  const labels = [];
  LINES.forEach((line, m) => {
    let points = "", last = null;
    for (let f = 5; f <= maxMhz; f++) {
      const a = smallest(m, 0, f, corner);
      if (a === null) break;
      points += `${X(f)},${Y(a)} `;
      last = [X(f), Y(a)];
    }
    if (!last) return;
    svg += `<polyline points="${points}" fill="none" stroke="${line.color}" stroke-width="2.5" stroke-dasharray="${line.dash}"/>
      <circle cx="${last[0]}" cy="${last[1]}" r="4" fill="${line.color}"/>`;
    // Plain % ends right on top of another line, so its label goes underneath.
    labels.push({ x: last[0] + 8, y: last[1] + (m === 0 ? 20 : 4), line });
  });
  // keep labels at least 15 units apart
  labels.sort((a, b) => a.y - b.y);
  labels.forEach((l, i) => { if (i && l.y - labels[i - 1].y < 15 && Math.abs(l.x - labels[i - 1].x) < 150) l.y = labels[i - 1].y + 15; });
  for (const l of labels) svg += `<text x="${l.x}" y="${l.y}" fill="${l.line.color}">${l.line.name}</text>`;
  $("compare-chart").innerHTML = svg;
}

$("mhz").addEventListener("input", drawCompare);
$("corner").addEventListener("change", drawCompare);
$("stage").addEventListener("change", drawCompare);
drawCompare();
