# Progress

## Last change

Branch `kernel/sketch-region-two-chains`. PR: https://github.com/eric-jusung/opencad/pull/115 (base `kernel/sketch-region-eight-arcs`).

`cad_sketch_extract_regions` keeps two line chains that do not touch. A 2 by 2 square with a quarter arc from `(1, 0)` to `(2, 1)`, and a copy shifted by 10 in x, reports two faces of area 3 + pi/4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps a line chain closed by one arc, and drops a separate lens that shares no point with it. The 2 by 2 square with a quarter arc from `(1, 0)` to `(2, 1)`, plus two radius-1 arcs centered at `(10, 0)` and `(11, 0)` from `(10.5, sqrt(3)/2)` to `(10.5, -sqrt(3)/2)`, should report the square face of area 3 + pi/4 and the lens face of area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-two-chains`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
