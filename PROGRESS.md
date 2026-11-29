# Progress

## Last change

Branch `kernel/sketch-region-twenty-five-chain`. PR: https://github.com/eric-jusung/opencad/pull/152 (base `kernel/sketch-region-twenty-four-chain`).

`cad_sketch_extract_regions` keeps a chain of twenty-five lenses. The chain of twenty-four, plus the arcs centered at `(0, 24*sqrt(3))` and `(1, 24*sqrt(3))`, from `(0.5, 47*sqrt(3)/2)` to `(0.5, 49*sqrt(3)/2)`, reports twenty-five faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of twenty-six lenses. Add the arcs centered at `(0, 25*sqrt(3))` and `(1, 25*sqrt(3))`, from `(0.5, 49*sqrt(3)/2)` to `(0.5, 51*sqrt(3)/2)`, to the chain of twenty-five. All twenty-six faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-twenty-five-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
