# Progress

## Last change

Branch `kernel/sketch-region-twenty-nine-chain`. PR: https://github.com/eric-jusung/opencad/pull/156 (base `kernel/sketch-region-twenty-eight-chain`).

`cad_sketch_extract_regions` keeps a chain of twenty-nine lenses. The chain of twenty-eight, plus the arcs centered at `(0, 28*sqrt(3))` and `(1, 28*sqrt(3))`, from `(0.5, 55*sqrt(3)/2)` to `(0.5, 57*sqrt(3)/2)`, reports twenty-nine faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of thirty lenses. Add the arcs centered at `(0, 29*sqrt(3))` and `(1, 29*sqrt(3))`, from `(0.5, 57*sqrt(3)/2)` to `(0.5, 59*sqrt(3)/2)`, to the chain of twenty-nine. All thirty faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-twenty-nine-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
