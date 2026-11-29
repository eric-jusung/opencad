# Progress

## Last change

Branch `kernel/sketch-region-twenty-chain`. PR: https://github.com/eric-jusung/opencad/pull/147 (base `kernel/sketch-region-nineteen-chain`).

`cad_sketch_extract_regions` keeps a chain of twenty lenses. The chain of nineteen, plus the arcs centered at `(0, 19*sqrt(3))` and `(1, 19*sqrt(3))`, from `(0.5, 37*sqrt(3)/2)` to `(0.5, 39*sqrt(3)/2)`, reports twenty faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of twenty-one lenses. Add the arcs centered at `(0, 20*sqrt(3))` and `(1, 20*sqrt(3))`, from `(0.5, 39*sqrt(3)/2)` to `(0.5, 41*sqrt(3)/2)`, to the chain of twenty. All twenty-one faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-twenty-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
