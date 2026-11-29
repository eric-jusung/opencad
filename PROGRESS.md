# Progress

## Last change

Branch `kernel/sketch-region-four-chain`. PR: https://github.com/eric-jusung/opencad/pull/131 (base `kernel/sketch-region-lens-chain`).

`cad_sketch_extract_regions` keeps a chain of four lenses. The chain of three, plus the arcs centered at `(0, 3*sqrt(3))` and `(1, 3*sqrt(3))`, from `(0.5, 5*sqrt(3)/2)` to `(0.5, 7*sqrt(3)/2)`, reports four faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of five lenses. Add the arcs centered at `(0, 4*sqrt(3))` and `(1, 4*sqrt(3))`, from `(0.5, 7*sqrt(3)/2)` to `(0.5, 9*sqrt(3)/2)`, to the chain of four. All five faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-four-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
