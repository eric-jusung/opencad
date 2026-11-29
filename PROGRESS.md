# Progress

## Last change

Branch `kernel/sketch-region-sixty-two-chain`. PR: https://github.com/eric-jusung/opencad/pull/189 (base `kernel/sketch-region-sixty-one-chain`).

`cad_sketch_extract_regions` keeps a chain of sixty-two lenses. The chain of sixty-one, plus the arcs centered at `(0, 61*sqrt(3))` and `(1, 61*sqrt(3))`, from `(0.5, 121*sqrt(3)/2)` to `(0.5, 123*sqrt(3)/2)`, reports sixty-two faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of sixty-three lenses. Add the arcs centered at `(0, 62*sqrt(3))` and `(1, 62*sqrt(3))`, from `(0.5, 123*sqrt(3)/2)` to `(0.5, 125*sqrt(3)/2)`, to the chain of sixty-two. All sixty-three faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-sixty-two-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
