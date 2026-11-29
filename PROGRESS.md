# Progress

## Last change

Branch `kernel/sketch-region-eighty-eight-chain`. PR: https://github.com/eric-jusung/opencad/pull/215 (base `kernel/sketch-region-eighty-seven-chain`).

`cad_sketch_extract_regions` keeps a chain of eighty-eight lenses. The chain of eighty-seven, plus the arcs centered at `(0, 87*sqrt(3))` and `(1, 87*sqrt(3))`, from `(0.5, 173*sqrt(3)/2)` to `(0.5, 175*sqrt(3)/2)`, reports eighty-eight faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of eighty-nine lenses. Add the arcs centered at `(0, 88*sqrt(3))` and `(1, 88*sqrt(3))`, from `(0.5, 175*sqrt(3)/2)` to `(0.5, 177*sqrt(3)/2)`, to the chain of eighty-eight. All eighty-nine faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eighty-eight-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
