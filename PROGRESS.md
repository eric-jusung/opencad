# Progress

## Last change

Branch `kernel/sketch-region-sixty-three-chain`. PR: https://github.com/eric-jusung/opencad/pull/190 (base `kernel/sketch-region-sixty-two-chain`).

`cad_sketch_extract_regions` keeps a chain of sixty-three lenses. The chain of sixty-two, plus the arcs centered at `(0, 62*sqrt(3))` and `(1, 62*sqrt(3))`, from `(0.5, 123*sqrt(3)/2)` to `(0.5, 125*sqrt(3)/2)`, reports sixty-three faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of sixty-four lenses. Add the arcs centered at `(0, 63*sqrt(3))` and `(1, 63*sqrt(3))`, from `(0.5, 125*sqrt(3)/2)` to `(0.5, 127*sqrt(3)/2)`, to the chain of sixty-three. All sixty-four faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-sixty-three-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
