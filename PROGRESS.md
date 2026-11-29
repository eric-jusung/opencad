# Progress

## Last change

Branch `kernel/sketch-region-seventy-chain`. PR: https://github.com/eric-jusung/opencad/pull/197 (base `kernel/sketch-region-sixty-nine-chain`).

`cad_sketch_extract_regions` keeps a chain of seventy lenses. The chain of sixty-nine, plus the arcs centered at `(0, 69*sqrt(3))` and `(1, 69*sqrt(3))`, from `(0.5, 137*sqrt(3)/2)` to `(0.5, 139*sqrt(3)/2)`, reports seventy faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of seventy-one lenses. Add the arcs centered at `(0, 70*sqrt(3))` and `(1, 70*sqrt(3))`, from `(0.5, 139*sqrt(3)/2)` to `(0.5, 141*sqrt(3)/2)`, to the chain of seventy. All seventy-one faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-seventy-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
