# Progress

## Last change

Branch `kernel/sketch-region-twenty-two-chain`. PR: https://github.com/eric-jusung/opencad/pull/149 (base `kernel/sketch-region-twenty-one-chain`).

`cad_sketch_extract_regions` keeps a chain of twenty-two lenses. The chain of twenty-one, plus the arcs centered at `(0, 21*sqrt(3))` and `(1, 21*sqrt(3))`, from `(0.5, 41*sqrt(3)/2)` to `(0.5, 43*sqrt(3)/2)`, reports twenty-two faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of twenty-three lenses. Add the arcs centered at `(0, 22*sqrt(3))` and `(1, 22*sqrt(3))`, from `(0.5, 43*sqrt(3)/2)` to `(0.5, 45*sqrt(3)/2)`, to the chain of twenty-two. All twenty-three faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-twenty-two-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
