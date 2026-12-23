| Method | Stages | Fastest clock, tt (MHz) | same netlist, ss (MHz) | its area (µm²) | Smallest area (µm²) | its clock, tt (MHz) | Smallest area that reaches 200 MHz, tt (µm²) |
|---|---|---|---|---|---|---|---|
| Plain % | 1 | 91 | 45 | 4141 | 3163 | 50 | cannot |
| Plain % | 2 | 91 | 46 | 4659 | 3506 | 49 | cannot |
| Plain % | 3 | 90 | 45 | 4674 | 3671 | 49 | cannot |
| Barrett | 1 | 226 | 111 | 5211 | 3652 | 130 | 5211 |
| Barrett | 2 | 335 | 166 | 5509 | 4242 | 206 | 4242 |
| Barrett | 3 | 361 | 177 | 5794 | 4533 | 208 | 4533 |
| Montgomery, two passes | 1 | 120 | 59 | 7661 | 5530 | 73 | cannot |
| Montgomery, two passes | 2 | 185 | 90 | 7925 | 5837 | 109 | cannot |
| Montgomery, two passes | 3 | 251 | 124 | 8317 | 6381 | 168 | 7833 |
| Shift and add | 1 | 103 | 51 | 6111 | 4243 | 63 | cannot |
| Shift and add | 2 | 169 | 83 | 6267 | 4661 | 102 | cannot |
| Shift and add | 3 | 234 | 117 | 6593 | 5080 | 138 | 6165 |
| Montgomery, one pass * | 1 | 227 | 113 | 3550 | 2658 | 150 | 3252 |
| Montgomery, one pass * | 2 | 280 | 138 | 3991 | 3204 | 173 | 3845 |
| Montgomery, one pass * | 3 | 323 | 158 | 4307 | 3541 | 201 | 3541 |

What recoding the constant multiplies saved (plain `*` against shifts and adds):

| Method | Stages | Fastest tt, `*` (MHz) | recoded (MHz) | Smallest area, `*` (µm²) | recoded (µm²) |
|---|---|---|---|---|---|
| Barrett | 1 | 185 | 226 | 6006 | 3652 |
| Barrett | 2 | 257 | 335 | 6604 | 4242 |
| Barrett | 3 | 267 | 361 | 6947 | 4533 |
| Montgomery, two passes | 1 | 100 | 120 | 9044 | 5530 |
| Montgomery, two passes | 2 | 159 | 185 | 9335 | 5837 |
| Montgomery, two passes | 3 | 206 | 251 | 9902 | 6381 |
| Montgomery, one pass * | 1 | 185 | 227 | 4354 | 2658 |
| Montgomery, one pass * | 2 | 279 | 280 | 4915 | 3204 |
| Montgomery, one pass * | 3 | 311 | 323 | 5248 | 3541 |
