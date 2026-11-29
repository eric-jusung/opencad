# Progress

## Last change

Branch `kernel/sketch-region-seven-arcs`. PR: https://github.com/eric-jusung/opencad/pull/113 (base `kernel/sketch-region-six-arcs`).

`cad_sketch_extract_regions` keeps seven arcs on one line chain. The same outline plus a semicircle of radius 0.5 from `(0, 2.5)` to `(0, 1.5)` centered at `(0, 2)` reports one face of area 12 + pi + 3*pi/8. The half-turn passes through `(-0.5, 2)`.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only seven arcs on a line chain. The same outline plus a semicircle of radius 0.5 from `(4, 1.5)` to `(4, 2.5)` centered at `(4, 2)` reports no region. That arc passes through `(4.5, 2)`. The face area should be 12 + pi + pi/2. Keep it on its own branch stacked on `kernel/sketch-region-seven-arcs`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
