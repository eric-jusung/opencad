# Progress

## Last change

Branch `kernel/sketch-region-three-rounds`. PR: https://github.com/eric-jusung/opencad/pull/122 (base `kernel/sketch-region-three-lenses`).

`cad_sketch_extract_regions` keeps three Reuleaux triangles that share no point. The arcs on `(0, 0)`, `(1, 0)`, and `(0.5, sqrt(3)/2)`, plus the same arcs shifted by 10 in x and by 20 in x, report three faces of area 0.5 * (pi - sqrt(3)).

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps a lens and drops the separate five-arc chain beside it. The 4 by 4 outline with four quarter arcs and a semicircle through `(2, -0.5)` has area 12 + pi + pi/8 alone. Beside a lens centered at `(20, 0)` and `(21, 0)`, both faces should be reported, the chain and the lens of area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-three-rounds`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
