# Progress

## Last change

Branch `kernel/sketch-region-eight-chain`. PR: https://github.com/eric-jusung/opencad/pull/135 (base `kernel/sketch-region-seven-chain`).

`cad_sketch_extract_regions` keeps a chain of eight lenses. The chain of seven, plus the arcs centered at `(0, 7*sqrt(3))` and `(1, 7*sqrt(3))`, from `(0.5, 13*sqrt(3)/2)` to `(0.5, 15*sqrt(3)/2)`, reports eight faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of nine lenses. Add the arcs centered at `(0, 8*sqrt(3))` and `(1, 8*sqrt(3))`, from `(0.5, 15*sqrt(3)/2)` to `(0.5, 17*sqrt(3)/2)`, to the chain of eight. All nine faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eight-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
