# Progress

## Last change

Branch `kernel/sketch-region-eight-lens`. PR: https://github.com/eric-jusung/opencad/pull/124 (base `kernel/sketch-region-chain-lens`).

`cad_sketch_extract_regions` keeps an eight-arc line chain and a lens that share no point. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)`, `(2, 4.5)`, `(-0.5, 2)`, and `(4.5, 2)` reports area 12 + pi + pi/2, and the lens centered at `(20, 0)` and `(21, 0)` reports area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps a Reuleaux triangle and drops the separate eight-arc chain beside it. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)`, `(2, 4.5)`, `(-0.5, 2)`, and `(4.5, 2)` has area 12 + pi + pi/2 alone. Beside arcs on `(20, 0)`, `(21, 0)`, and `(20.5, sqrt(3)/2)`, both faces should be reported, the chain and the triangle of area 0.5 * (pi - sqrt(3)). Keep it on its own branch stacked on `kernel/sketch-region-eight-lens`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
