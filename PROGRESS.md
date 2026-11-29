# Progress

## Last change

Branch `kernel/sketch-region-two-arcs`. PR: https://github.com/eric-jusung/opencad/pull/108 (base `kernel/sketch-region-arc-loop`).

`cad_sketch_extract_regions` keeps two arcs on one line chain. A 3 by 3 square with quarter arcs of radius 1 from `(0, 1)` to `(1, 0)` and from `(2, 0)` to `(3, 1)` reports one face of area 7 + pi/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only two arcs on a line chain. A 4 by 4 square with quarter arcs of radius 1 at `(0, 0)`, `(4, 0)`, and `(4, 4)` reports no region. The arcs run from `(0, 1)` to `(1, 0)`, from `(3, 0)` to `(4, 1)`, and from `(4, 3)` to `(3, 4)`. They should report one face of area 13 + 3*pi/4. Keep it on its own branch stacked on `kernel/sketch-region-two-arcs`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
