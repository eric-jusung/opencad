# Progress

## Last change

Branch `kernel/sketch-region-six-chain`. PR: https://github.com/eric-jusung/opencad/pull/133 (base `kernel/sketch-region-five-chain`).

`cad_sketch_extract_regions` keeps a chain of six lenses. The chain of five, plus the arcs centered at `(0, 5*sqrt(3))` and `(1, 5*sqrt(3))`, from `(0.5, 9*sqrt(3)/2)` to `(0.5, 11*sqrt(3)/2)`, reports six faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of seven lenses. Add the arcs centered at `(0, 6*sqrt(3))` and `(1, 6*sqrt(3))`, from `(0.5, 11*sqrt(3)/2)` to `(0.5, 13*sqrt(3)/2)`, to the chain of six. All seven faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-six-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
