# Progress

## Last change

Branch `kernel/sketch-region-ninety-one-chain`. PR: https://github.com/eric-jusung/opencad/pull/218 (base `kernel/sketch-region-ninety-chain`).

`cad_sketch_extract_regions` keeps a chain of ninety-one lenses. The chain of ninety, plus the arcs centered at `(0, 90*sqrt(3))` and `(1, 90*sqrt(3))`, from `(0.5, 179*sqrt(3)/2)` to `(0.5, 181*sqrt(3)/2)`, reports ninety-one faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of ninety-two lenses. Add the arcs centered at `(0, 91*sqrt(3))` and `(1, 91*sqrt(3))`, from `(0.5, 181*sqrt(3)/2)` to `(0.5, 183*sqrt(3)/2)`, to the chain of ninety-one. All ninety-two faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-ninety-one-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
