# Progress

## Last change

Branch `kernel/sketch-region-eighty-nine-chain`. PR: https://github.com/eric-jusung/opencad/pull/216 (base `kernel/sketch-region-eighty-eight-chain`).

`cad_sketch_extract_regions` keeps a chain of eighty-nine lenses. The chain of eighty-eight, plus the arcs centered at `(0, 88*sqrt(3))` and `(1, 88*sqrt(3))`, from `(0.5, 175*sqrt(3)/2)` to `(0.5, 177*sqrt(3)/2)`, reports eighty-nine faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of ninety lenses. Add the arcs centered at `(0, 89*sqrt(3))` and `(1, 89*sqrt(3))`, from `(0.5, 177*sqrt(3)/2)` to `(0.5, 179*sqrt(3)/2)`, to the chain of eighty-nine. All ninety faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eighty-nine-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
