# Progress

## Last change

Branch `kernel/sketch-region-three-arcs`. PR: https://github.com/eric-jusung/opencad/pull/109 (base `kernel/sketch-region-two-arcs`).

`cad_sketch_extract_regions` keeps three arcs on one line chain. A 4 by 4 square with quarter arcs of radius 1 from `(0, 1)` to `(1, 0)`, from `(3, 0)` to `(4, 1)`, and from `(4, 3)` to `(3, 4)` reports one face of area 13 + 3*pi/4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only three arcs on a line chain. A 4 by 4 square with quarter arcs of radius 1 at all four corners reports no region. The arcs run from `(0, 1)` to `(1, 0)`, from `(3, 0)` to `(4, 1)`, from `(4, 3)` to `(3, 4)`, and from `(1, 4)` to `(0, 3)`. They should report one face of area 12 + pi. Keep it on its own branch stacked on `kernel/sketch-region-three-arcs`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
