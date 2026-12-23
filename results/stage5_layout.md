| Method | Stages | Clock target (ns) | Fastest clock, tt (MHz) | same, ss (MHz) | Cell area (µm²) | Route, Magic, KLayout DRC errors | LVS errors | Hold violations | Max slew / cap violations |
|---|---|---|---|---|---|---|---|---|---|
| Plain % | 1 | 12.1 | 80 | 42 | 6753 | 0, 0, 0 | 0 | 0 | 17 / 0 |
| Plain % | 2 | 12.1 | 81 | 43 | 7476 | 0, 0, 0 | 0 | 0 | 14 / 0 |
| Plain % | 3 | 12.3 | 79 | 41 | 7875 | 0, 0, 0 | 0 | 0 | 16 / 0 |
| Barrett | 1 | 4.9 | 190 | 99 | 7705 | 0, 0, 0 | 0 | 0 | 10 / 0 |
| Barrett | 2 | 3.3 | 286 | 152 | 8516 | 0, 0, 0 | 0 | 0 | 5 / 0 |
| Barrett | 3 | 3 | 292 | 156 | 8705 | 0, 0, 0 | 0 | 0 | 4 / 0 |
| Montgomery, two passes | 1 | 9.2 | 100 | 51 | 10384 | 0, 0, 0 | 0 | 0 | 5 / 0 |
| Montgomery, two passes | 2 | 5.9 | 152 | 80 | 11036 | 0, 0, 0 | 0 | 0 | 18 / 0 |
| Montgomery, two passes | 3 | 4.4 | 210 | 111 | 11972 | 0, 0, 0 | 0 | 0 | 10 / 0 |
| Shift and add | 1 | 10.7 | 89 | 47 | 9121 | 0, 0, 0 | 0 | 0 | 32 / 1 |
| Shift and add | 2 | 6.5 | 146 | 77 | 9205 | 0, 0, 0 | 0 | 0 | 18 / 0 |
| Shift and add | 3 | 4.7 | 198 | 107 | 9261 | 0, 0, 0 | 0 | 0 | 10 / 0 |
| Montgomery, one pass * | 1 | 4.9 | 182 | 97 | 5564 | 0, 0, 0 | 0 | 0 | 3 / 0 |
| Montgomery, one pass * | 2 | 3.9 | 223 | 118 | 6197 | 0, 0, 0 | 0 | 0 | 8 / 0 |
| Montgomery, one pass * | 3 | 3.4 | 256 | 136 | 6279 | 0, 0, 0 | 0 | 0 | 0 / 0 |
