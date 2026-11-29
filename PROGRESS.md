# Progress

## Last change

Branch `kernel/sketch-region-fifteen-chain`. PR: https://github.com/eric-jusung/opencad/pull/142 (base `kernel/sketch-region-fourteen-chain`).

`cad_sketch_extract_regions` keeps a chain of fifteen lenses. The chain of fourteen, plus the arcs centered at `(0, 14*sqrt(3))` and `(1, 14*sqrt(3))`, from `(0.5, 27*sqrt(3)/2)` to `(0.5, 29*sqrt(3)/2)`, reports fifteen faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of sixteen lenses. Add the arcs centered at `(0, 15*sqrt(3))` and `(1, 15*sqrt(3))`, from `(0.5, 29*sqrt(3)/2)` to `(0.5, 31*sqrt(3)/2)`, to the chain of fifteen. All sixteen faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-fifteen-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
