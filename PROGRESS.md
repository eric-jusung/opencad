# Progress

## Last change

Branch `kernel/sketch-region-nineteen-chain`. PR: https://github.com/eric-jusung/opencad/pull/146 (base `kernel/sketch-region-eighteen-chain`).

`cad_sketch_extract_regions` keeps a chain of nineteen lenses. The chain of eighteen, plus the arcs centered at `(0, 18*sqrt(3))` and `(1, 18*sqrt(3))`, from `(0.5, 35*sqrt(3)/2)` to `(0.5, 37*sqrt(3)/2)`, reports nineteen faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of twenty lenses. Add the arcs centered at `(0, 19*sqrt(3))` and `(1, 19*sqrt(3))`, from `(0.5, 37*sqrt(3)/2)` to `(0.5, 39*sqrt(3)/2)`, to the chain of nineteen. All twenty faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-nineteen-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
