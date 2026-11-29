# Progress

## Last change

Branch `kernel/sketch-region-eighty-one-chain`. PR: https://github.com/eric-jusung/opencad/pull/208 (base `kernel/sketch-region-eighty-chain`).

`cad_sketch_extract_regions` keeps a chain of eighty-one lenses. The chain of eighty, plus the arcs centered at `(0, 80*sqrt(3))` and `(1, 80*sqrt(3))`, from `(0.5, 159*sqrt(3)/2)` to `(0.5, 161*sqrt(3)/2)`, reports eighty-one faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of eighty-two lenses. Add the arcs centered at `(0, 81*sqrt(3))` and `(1, 81*sqrt(3))`, from `(0.5, 161*sqrt(3)/2)` to `(0.5, 163*sqrt(3)/2)`, to the chain of eighty-one. All eighty-two faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eighty-one-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
