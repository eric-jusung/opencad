# Progress

## Last change

Branch `kernel/sketch-region-sixteen-chain`. PR: https://github.com/eric-jusung/opencad/pull/143 (base `kernel/sketch-region-fifteen-chain`).

`cad_sketch_extract_regions` keeps a chain of sixteen lenses. The chain of fifteen, plus the arcs centered at `(0, 15*sqrt(3))` and `(1, 15*sqrt(3))`, from `(0.5, 29*sqrt(3)/2)` to `(0.5, 31*sqrt(3)/2)`, reports sixteen faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of seventeen lenses. Add the arcs centered at `(0, 16*sqrt(3))` and `(1, 16*sqrt(3))`, from `(0.5, 31*sqrt(3)/2)` to `(0.5, 33*sqrt(3)/2)`, to the chain of sixteen. All seventeen faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-sixteen-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
