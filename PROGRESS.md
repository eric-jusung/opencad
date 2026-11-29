# Progress

## Last change

Branch `kernel/sketch-region-seventy-one-chain`. PR: https://github.com/eric-jusung/opencad/pull/198 (base `kernel/sketch-region-seventy-chain`).

`cad_sketch_extract_regions` keeps a chain of seventy-one lenses. The chain of seventy, plus the arcs centered at `(0, 70*sqrt(3))` and `(1, 70*sqrt(3))`, from `(0.5, 139*sqrt(3)/2)` to `(0.5, 141*sqrt(3)/2)`, reports seventy-one faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of seventy-two lenses. Add the arcs centered at `(0, 71*sqrt(3))` and `(1, 71*sqrt(3))`, from `(0.5, 141*sqrt(3)/2)` to `(0.5, 143*sqrt(3)/2)`, to the chain of seventy-one. All seventy-two faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-seventy-one-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
