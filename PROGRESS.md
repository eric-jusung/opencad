# Progress

## Last change

Branch `kernel/sketch-region-six-arcs`. PR: https://github.com/eric-jusung/opencad/pull/112 (base `kernel/sketch-region-five-arcs`).

`cad_sketch_extract_regions` keeps six arcs on one line chain. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)` and `(2, 4.5)` reports one face of area 12 + pi + pi/4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only six arcs on a line chain. The same outline plus a semicircle of radius 0.5 from `(0, 2.5)` to `(0, 1.5)` centered at `(0, 2)` reports no region. That arc passes through `(-0.5, 2)`. The face area should be 12 + pi + 3*pi/8. Keep it on its own branch stacked on `kernel/sketch-region-six-arcs`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
