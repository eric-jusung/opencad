# Progress

## Last change

Branch `kernel/sketch-region-eight-round`. PR: https://github.com/eric-jusung/opencad/pull/125 (base `kernel/sketch-region-eight-lens`).

`cad_sketch_extract_regions` keeps an eight-arc line chain and a Reuleaux triangle that share no point. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)`, `(2, 4.5)`, `(-0.5, 2)`, and `(4.5, 2)` reports area 12 + pi + pi/2, and the arcs on `(20, 0)`, `(21, 0)`, and `(20.5, sqrt(3)/2)` report area 0.5 * (pi - sqrt(3)).

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps two lenses and drops the separate eight-arc chain beside them. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)`, `(2, 4.5)`, `(-0.5, 2)`, and `(4.5, 2)` has area 12 + pi + pi/2 alone. Beside lenses centered at `(20, 0)` and `(21, 0)`, and at `(30, 0)` and `(31, 0)`, all three faces should be reported, the chain and two lenses of area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eight-round`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
