# Progress

## Last change

Branch `kernel/sketch-region-five-chain`. PR: https://github.com/eric-jusung/opencad/pull/132 (base `kernel/sketch-region-four-chain`).

`cad_sketch_extract_regions` keeps a chain of five lenses. The chain of four, plus the arcs centered at `(0, 4*sqrt(3))` and `(1, 4*sqrt(3))`, from `(0.5, 7*sqrt(3)/2)` to `(0.5, 9*sqrt(3)/2)`, reports five faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of six lenses. Add the arcs centered at `(0, 5*sqrt(3))` and `(1, 5*sqrt(3))`, from `(0.5, 9*sqrt(3)/2)` to `(0.5, 11*sqrt(3)/2)`, to the chain of five. All six faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-five-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
