# Progress

## Last change

Branch `kernel/sketch-region-seven-chain`. PR: https://github.com/eric-jusung/opencad/pull/134 (base `kernel/sketch-region-six-chain`).

`cad_sketch_extract_regions` keeps a chain of seven lenses. The chain of six, plus the arcs centered at `(0, 6*sqrt(3))` and `(1, 6*sqrt(3))`, from `(0.5, 11*sqrt(3)/2)` to `(0.5, 13*sqrt(3)/2)`, reports seven faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of eight lenses. Add the arcs centered at `(0, 7*sqrt(3))` and `(1, 7*sqrt(3))`, from `(0.5, 13*sqrt(3)/2)` to `(0.5, 15*sqrt(3)/2)`, to the chain of seven. All eight faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-seven-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
