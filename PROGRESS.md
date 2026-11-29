# Progress

## Last change

Branch `kernel/sketch-region-eight-arcs`. PR: https://github.com/eric-jusung/opencad/pull/114 (base `kernel/sketch-region-seven-arcs`).

`cad_sketch_extract_regions` keeps eight arcs on one line chain. The same outline plus a semicircle of radius 0.5 from `(4, 1.5)` to `(4, 2.5)` centered at `(4, 2)` reports one face of area 12 + pi + pi/2. The half-turn passes through `(4.5, 2)`.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps one line chain closed by an arc, and drops a second chain that does not touch it. A 2 by 2 square with a quarter arc from `(1, 0)` to `(2, 1)`, and a copy shifted by 10 in x, should report two faces of area 3 + pi/4. Keep it on its own branch stacked on `kernel/sketch-region-eight-arcs`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
