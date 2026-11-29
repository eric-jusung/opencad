# Progress

## Last change

Branch `kernel/sketch-region-fifty-four-chain`. PR: https://github.com/eric-jusung/opencad/pull/181 (base `kernel/sketch-region-fifty-three-chain`).

`cad_sketch_extract_regions` keeps a chain of fifty-four lenses. The chain of fifty-three, plus the arcs centered at `(0, 53*sqrt(3))` and `(1, 53*sqrt(3))`, from `(0.5, 105*sqrt(3)/2)` to `(0.5, 107*sqrt(3)/2)`, reports fifty-four faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of fifty-five lenses. Add the arcs centered at `(0, 54*sqrt(3))` and `(1, 54*sqrt(3))`, from `(0.5, 107*sqrt(3)/2)` to `(0.5, 109*sqrt(3)/2)`, to the chain of fifty-four. All fifty-five faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-fifty-four-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
