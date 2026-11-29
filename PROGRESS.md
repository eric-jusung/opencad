# Progress

## Last change

Branch `kernel/sketch-region-ninety-chain`. PR: https://github.com/eric-jusung/opencad/pull/217 (base `kernel/sketch-region-eighty-nine-chain`).

`cad_sketch_extract_regions` keeps a chain of ninety lenses. The chain of eighty-nine, plus the arcs centered at `(0, 89*sqrt(3))` and `(1, 89*sqrt(3))`, from `(0.5, 177*sqrt(3)/2)` to `(0.5, 179*sqrt(3)/2)`, reports ninety faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of ninety-one lenses. Add the arcs centered at `(0, 90*sqrt(3))` and `(1, 90*sqrt(3))`, from `(0.5, 179*sqrt(3)/2)` to `(0.5, 181*sqrt(3)/2)`, to the chain of ninety. All ninety-one faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-ninety-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
