# Progress

## Last change

Branch `kernel/sketch-region-twenty-six-chain`. PR: https://github.com/eric-jusung/opencad/pull/153 (base `kernel/sketch-region-twenty-five-chain`).

`cad_sketch_extract_regions` keeps a chain of twenty-six lenses. The chain of twenty-five, plus the arcs centered at `(0, 25*sqrt(3))` and `(1, 25*sqrt(3))`, from `(0.5, 49*sqrt(3)/2)` to `(0.5, 51*sqrt(3)/2)`, reports twenty-six faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of twenty-seven lenses. Add the arcs centered at `(0, 26*sqrt(3))` and `(1, 26*sqrt(3))`, from `(0.5, 51*sqrt(3)/2)` to `(0.5, 53*sqrt(3)/2)`, to the chain of twenty-six. All twenty-seven faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-twenty-six-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
