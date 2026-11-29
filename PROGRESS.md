# Progress

## Last change

Branch `kernel/sketch-region-five-arcs`. PR: https://github.com/eric-jusung/opencad/pull/111 (base `kernel/sketch-region-four-arcs`).

`cad_sketch_extract_regions` keeps five arcs on one line chain. A 4 by 4 square with quarter arcs of radius 1 at all four corners, plus a semicircle of radius 0.5 from `(1.5, 0)` to `(2.5, 0)` centered at `(2, 0)`, reports one face of area 12 + pi + pi/8. The half-turn passes through `(2, -0.5)`.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only five arcs on a line chain. The same outline plus a second semicircle of radius 0.5 from `(2.5, 4)` to `(1.5, 4)` centered at `(2, 4)` reports no region. That arc passes through `(2, 4.5)`. The face area should be 12 + pi + pi/4. Keep it on its own branch stacked on `kernel/sketch-region-five-arcs`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
