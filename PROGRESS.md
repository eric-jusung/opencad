# Progress

## Last change

Branch `kernel/sketch-region-seventy-four-chain`. PR: https://github.com/eric-jusung/opencad/pull/201 (base `kernel/sketch-region-seventy-three-chain`).

`cad_sketch_extract_regions` keeps a chain of seventy-four lenses. The chain of seventy-three, plus the arcs centered at `(0, 73*sqrt(3))` and `(1, 73*sqrt(3))`, from `(0.5, 145*sqrt(3)/2)` to `(0.5, 147*sqrt(3)/2)`, reports seventy-four faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of seventy-five lenses. Add the arcs centered at `(0, 74*sqrt(3))` and `(1, 74*sqrt(3))`, from `(0.5, 147*sqrt(3)/2)` to `(0.5, 149*sqrt(3)/2)`, to the chain of seventy-four. All seventy-five faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-seventy-four-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
