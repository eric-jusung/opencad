# Progress

## Last change

Branch `kernel/sketch-region-arc-loop`. PR: https://github.com/eric-jusung/opencad/pull/107 (base `kernel/sketch-region-lens`).

`cad_sketch_extract_regions` keeps a line chain closed by one arc. Lines `(0, 0)-(1, 0)`, `(2, 1)-(2, 2)`, `(2, 2)-(0, 2)`, and `(0, 2)-(0, 0)`, plus an arc of radius 1 centered at `(1, 1)` from `(1, 0)` to `(2, 1)`, report one face of area 3 + pi/4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only one arc on a line chain. A 3 by 3 square with quarter arcs of radius 1 at `(0, 0)` and `(3, 0)` reports no region. The arcs run from `(0, 1)` to `(1, 0)` and from `(2, 0)` to `(3, 1)`, with the remaining sides as lines. They should report one face of area 7 + pi/2. Keep it on its own branch stacked on `kernel/sketch-region-arc-loop`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
