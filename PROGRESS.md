# Progress

## Last change

Branch `kernel/sketch-region-eight-lenses`. PR: https://github.com/eric-jusung/opencad/pull/126 (base `kernel/sketch-region-eight-round`).

`cad_sketch_extract_regions` keeps an eight-arc line chain and two lenses that share no point. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)`, `(2, 4.5)`, `(-0.5, 2)`, and `(4.5, 2)` reports area 12 + pi + pi/2. The lenses centered at `(20, 0)` and `(21, 0)`, and at `(30, 0)` and `(31, 0)`, each report area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps three lenses and drops the separate eight-arc chain beside them. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)`, `(2, 4.5)`, `(-0.5, 2)`, and `(4.5, 2)` has area 12 + pi + pi/2 alone. Beside lenses centered at `(20, 0)` and `(21, 0)`, at `(30, 0)` and `(31, 0)`, and at `(40, 0)` and `(41, 0)`, all four faces should be reported, the chain and three lenses of area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eight-lenses`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
