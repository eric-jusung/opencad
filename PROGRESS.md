# Progress

## Last change

Branch `kernel/sketch-region-fifty-six-chain`. PR: https://github.com/eric-jusung/opencad/pull/183 (base `kernel/sketch-region-fifty-five-chain`).

`cad_sketch_extract_regions` keeps a chain of fifty-six lenses. The chain of fifty-five, plus the arcs centered at `(0, 55*sqrt(3))` and `(1, 55*sqrt(3))`, from `(0.5, 109*sqrt(3)/2)` to `(0.5, 111*sqrt(3)/2)`, reports fifty-six faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of fifty-seven lenses. Add the arcs centered at `(0, 56*sqrt(3))` and `(1, 56*sqrt(3))`, from `(0.5, 111*sqrt(3)/2)` to `(0.5, 113*sqrt(3)/2)`, to the chain of fifty-six. All fifty-seven faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-fifty-six-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
