# Progress

## Last change

Branch `kernel/sketch-region-thirteen-chain`. PR: https://github.com/eric-jusung/opencad/pull/140 (base `kernel/sketch-region-twelve-chain`).

`cad_sketch_extract_regions` keeps a chain of thirteen lenses. The chain of twelve, plus the arcs centered at `(0, 12*sqrt(3))` and `(1, 12*sqrt(3))`, from `(0.5, 23*sqrt(3)/2)` to `(0.5, 25*sqrt(3)/2)`, reports thirteen faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of fourteen lenses. Add the arcs centered at `(0, 13*sqrt(3))` and `(1, 13*sqrt(3))`, from `(0.5, 25*sqrt(3)/2)` to `(0.5, 27*sqrt(3)/2)`, to the chain of thirteen. All fourteen faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-thirteen-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
