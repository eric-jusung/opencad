# Progress

## Last change

Branch `kernel/sketch-region-fourteen-chain`. PR: https://github.com/eric-jusung/opencad/pull/141 (base `kernel/sketch-region-thirteen-chain`).

`cad_sketch_extract_regions` keeps a chain of fourteen lenses. The chain of thirteen, plus the arcs centered at `(0, 13*sqrt(3))` and `(1, 13*sqrt(3))`, from `(0.5, 25*sqrt(3)/2)` to `(0.5, 27*sqrt(3)/2)`, reports fourteen faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of fifteen lenses. Add the arcs centered at `(0, 14*sqrt(3))` and `(1, 14*sqrt(3))`, from `(0.5, 27*sqrt(3)/2)` to `(0.5, 29*sqrt(3)/2)`, to the chain of fourteen. All fifteen faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-fourteen-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
