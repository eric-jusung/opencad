# Progress

## Last change

Branch `kernel/sketch-region-eight-three-lenses`. PR: https://github.com/eric-jusung/opencad/pull/127 (base `kernel/sketch-region-eight-lenses`).

`cad_sketch_extract_regions` keeps an eight-arc line chain and three lenses that share no point. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)`, `(2, 4.5)`, `(-0.5, 2)`, and `(4.5, 2)` reports area 12 + pi + pi/2. The lenses centered at `(20, 0)` and `(21, 0)`, at `(30, 0)` and `(31, 0)`, and at `(40, 0)` and `(41, 0)` each report area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps three lenses and drops a fourth lens that shares no point with them. The arcs centered at `(0, 0)` and `(1, 0)`, plus the same arcs shifted by 10, by 20, and by 30 in x, should report four faces of area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eight-three-lenses`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
