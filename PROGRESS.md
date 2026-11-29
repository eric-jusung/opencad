# Progress

## Last change

Branch `kernel/sketch-region-twenty-four-chain`. PR: https://github.com/eric-jusung/opencad/pull/151 (base `kernel/sketch-region-twenty-three-chain`).

`cad_sketch_extract_regions` keeps a chain of twenty-four lenses. The chain of twenty-three, plus the arcs centered at `(0, 23*sqrt(3))` and `(1, 23*sqrt(3))`, from `(0.5, 45*sqrt(3)/2)` to `(0.5, 47*sqrt(3)/2)`, reports twenty-four faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of twenty-five lenses. Add the arcs centered at `(0, 24*sqrt(3))` and `(1, 24*sqrt(3))`, from `(0.5, 47*sqrt(3)/2)` to `(0.5, 49*sqrt(3)/2)`, to the chain of twenty-four. All twenty-five faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-twenty-four-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
