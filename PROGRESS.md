# Progress

## Last change

Branch `kernel/sketch-region-fifty-three-chain`. PR: https://github.com/eric-jusung/opencad/pull/180 (base `kernel/sketch-region-fifty-two-chain`).

`cad_sketch_extract_regions` keeps a chain of fifty-three lenses. The chain of fifty-two, plus the arcs centered at `(0, 52*sqrt(3))` and `(1, 52*sqrt(3))`, from `(0.5, 103*sqrt(3)/2)` to `(0.5, 105*sqrt(3)/2)`, reports fifty-three faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of fifty-four lenses. Add the arcs centered at `(0, 53*sqrt(3))` and `(1, 53*sqrt(3))`, from `(0.5, 105*sqrt(3)/2)` to `(0.5, 107*sqrt(3)/2)`, to the chain of fifty-three. All fifty-four faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-fifty-three-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
