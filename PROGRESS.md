# Progress

## Last change

Branch `kernel/sketch-region-sixty-four-chain`. PR: https://github.com/eric-jusung/opencad/pull/191 (base `kernel/sketch-region-sixty-three-chain`).

`cad_sketch_extract_regions` keeps a chain of sixty-four lenses. The chain of sixty-three, plus the arcs centered at `(0, 63*sqrt(3))` and `(1, 63*sqrt(3))`, from `(0.5, 125*sqrt(3)/2)` to `(0.5, 127*sqrt(3)/2)`, reports sixty-four faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of sixty-five lenses. Add the arcs centered at `(0, 64*sqrt(3))` and `(1, 64*sqrt(3))`, from `(0.5, 127*sqrt(3)/2)` to `(0.5, 129*sqrt(3)/2)`, to the chain of sixty-four. All sixty-five faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-sixty-four-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
