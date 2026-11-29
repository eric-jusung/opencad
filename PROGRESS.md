# Progress

## Last change

Branch `kernel/sketch-region-sixty-nine-chain`. PR: https://github.com/eric-jusung/opencad/pull/196 (base `kernel/sketch-region-sixty-eight-chain`).

`cad_sketch_extract_regions` keeps a chain of sixty-nine lenses. The chain of sixty-eight, plus the arcs centered at `(0, 68*sqrt(3))` and `(1, 68*sqrt(3))`, from `(0.5, 135*sqrt(3)/2)` to `(0.5, 137*sqrt(3)/2)`, reports sixty-nine faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of seventy lenses. Add the arcs centered at `(0, 69*sqrt(3))` and `(1, 69*sqrt(3))`, from `(0.5, 137*sqrt(3)/2)` to `(0.5, 139*sqrt(3)/2)`, to the chain of sixty-nine. All seventy faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-sixty-nine-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
