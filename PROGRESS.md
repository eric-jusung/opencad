# Progress

## Last change

Branch `kernel/sketch-region-four-arcs`. PR: https://github.com/eric-jusung/opencad/pull/110 (base `kernel/sketch-region-three-arcs`).

`cad_sketch_extract_regions` keeps four arcs on one line chain. A 4 by 4 square with quarter arcs of radius 1 at all four corners reports one face of area 12 + pi.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only four arcs on a line chain. A 4 by 4 square with those four quarter arcs, plus a semicircle of radius 0.5 from `(1.5, 0)` to `(2.5, 0)` centered at `(2, 0)` and bulging through `(2, -0.5)`, reports no region. It should report one face of area 12 + pi + pi/8. Keep it on its own branch stacked on `kernel/sketch-region-four-arcs`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
