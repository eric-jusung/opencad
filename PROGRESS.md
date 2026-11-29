# Progress

## Last change

Branch `kernel/sketch-region-eighty-seven-chain`. PR: https://github.com/eric-jusung/opencad/pull/214 (base `kernel/sketch-region-eighty-six-chain`).

`cad_sketch_extract_regions` keeps a chain of eighty-seven lenses. The chain of eighty-six, plus the arcs centered at `(0, 86*sqrt(3))` and `(1, 86*sqrt(3))`, from `(0.5, 171*sqrt(3)/2)` to `(0.5, 173*sqrt(3)/2)`, reports eighty-seven faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of eighty-eight lenses. Add the arcs centered at `(0, 87*sqrt(3))` and `(1, 87*sqrt(3))`, from `(0.5, 173*sqrt(3)/2)` to `(0.5, 175*sqrt(3)/2)`, to the chain of eighty-seven. All eighty-eight faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eighty-seven-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
