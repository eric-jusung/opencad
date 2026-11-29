# Progress

## Last change

Branch `kernel/sketch-region-chain-lens`. PR: https://github.com/eric-jusung/opencad/pull/123 (base `kernel/sketch-region-three-rounds`).

`cad_sketch_extract_regions` keeps a five-arc line chain and a lens that share no point. The 4 by 4 outline with four quarter arcs and a semicircle through `(2, -0.5)` reports area 12 + pi + pi/8, and the lens centered at `(20, 0)` and `(21, 0)` reports area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps a lens and drops the separate eight-arc chain beside it. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)`, `(2, 4.5)`, `(-0.5, 2)`, and `(4.5, 2)` has area 12 + pi + pi/2 alone. Beside a lens centered at `(20, 0)` and `(21, 0)`, both faces should be reported, the chain and the lens of area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-chain-lens`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
