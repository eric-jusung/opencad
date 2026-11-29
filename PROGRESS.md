# Progress

## Last change

Branch `kernel/sketch-region-seventy-three-chain`. PR: https://github.com/eric-jusung/opencad/pull/200 (base `kernel/sketch-region-seventy-two-chain`).

`cad_sketch_extract_regions` keeps a chain of seventy-three lenses. The chain of seventy-two, plus the arcs centered at `(0, 72*sqrt(3))` and `(1, 72*sqrt(3))`, from `(0.5, 143*sqrt(3)/2)` to `(0.5, 145*sqrt(3)/2)`, reports seventy-three faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of seventy-four lenses. Add the arcs centered at `(0, 73*sqrt(3))` and `(1, 73*sqrt(3))`, from `(0.5, 145*sqrt(3)/2)` to `(0.5, 147*sqrt(3)/2)`, to the chain of seventy-three. All seventy-four faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-seventy-three-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
