# Progress

## Last change

Branch `kernel/sketch-region-twenty-one-chain`. PR: https://github.com/eric-jusung/opencad/pull/148 (base `kernel/sketch-region-twenty-chain`).

`cad_sketch_extract_regions` keeps a chain of twenty-one lenses. The chain of twenty, plus the arcs centered at `(0, 20*sqrt(3))` and `(1, 20*sqrt(3))`, from `(0.5, 39*sqrt(3)/2)` to `(0.5, 41*sqrt(3)/2)`, reports twenty-one faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of twenty-two lenses. Add the arcs centered at `(0, 21*sqrt(3))` and `(1, 21*sqrt(3))`, from `(0.5, 41*sqrt(3)/2)` to `(0.5, 43*sqrt(3)/2)`, to the chain of twenty-one. All twenty-two faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-twenty-one-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
