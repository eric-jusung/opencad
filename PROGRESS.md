# Progress

## Last change

Branch `kernel/sketch-region-thirty-seven-chain`. PR: https://github.com/eric-jusung/opencad/pull/164 (base `kernel/sketch-region-thirty-six-chain`).

`cad_sketch_extract_regions` keeps a chain of thirty-seven lenses. The chain of thirty-six, plus the arcs centered at `(0, 36*sqrt(3))` and `(1, 36*sqrt(3))`, from `(0.5, 71*sqrt(3)/2)` to `(0.5, 73*sqrt(3)/2)`, reports thirty-seven faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of thirty-eight lenses. Add the arcs centered at `(0, 37*sqrt(3))` and `(1, 37*sqrt(3))`, from `(0.5, 73*sqrt(3)/2)` to `(0.5, 75*sqrt(3)/2)`, to the chain of thirty-seven. All thirty-eight faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-thirty-seven-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
