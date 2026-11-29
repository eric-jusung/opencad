# Progress

## Last change

Branch `kernel/sketch-region-eighty-two-chain`. PR: https://github.com/eric-jusung/opencad/pull/209 (base `kernel/sketch-region-eighty-one-chain`).

`cad_sketch_extract_regions` keeps a chain of eighty-two lenses. The chain of eighty-one, plus the arcs centered at `(0, 81*sqrt(3))` and `(1, 81*sqrt(3))`, from `(0.5, 161*sqrt(3)/2)` to `(0.5, 163*sqrt(3)/2)`, reports eighty-two faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of eighty-three lenses. Add the arcs centered at `(0, 82*sqrt(3))` and `(1, 82*sqrt(3))`, from `(0.5, 163*sqrt(3)/2)` to `(0.5, 165*sqrt(3)/2)`, to the chain of eighty-two. All eighty-three faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eighty-two-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
