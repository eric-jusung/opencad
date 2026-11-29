# Progress

## Last change

Branch `kernel/sketch-region-thirty-nine-chain`. PR: https://github.com/eric-jusung/opencad/pull/166 (base `kernel/sketch-region-thirty-eight-chain`).

`cad_sketch_extract_regions` keeps a chain of thirty-nine lenses. The chain of thirty-eight, plus the arcs centered at `(0, 38*sqrt(3))` and `(1, 38*sqrt(3))`, from `(0.5, 75*sqrt(3)/2)` to `(0.5, 77*sqrt(3)/2)`, reports thirty-nine faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of forty lenses. Add the arcs centered at `(0, 39*sqrt(3))` and `(1, 39*sqrt(3))`, from `(0.5, 77*sqrt(3)/2)` to `(0.5, 79*sqrt(3)/2)`, to the chain of thirty-nine. All forty faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-thirty-nine-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
