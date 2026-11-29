# Progress

## Last change

Branch `kernel/sketch-region-sixty-one-chain`. PR: https://github.com/eric-jusung/opencad/pull/188 (base `kernel/sketch-region-sixty-chain`).

`cad_sketch_extract_regions` keeps a chain of sixty-one lenses. The chain of sixty, plus the arcs centered at `(0, 60*sqrt(3))` and `(1, 60*sqrt(3))`, from `(0.5, 119*sqrt(3)/2)` to `(0.5, 121*sqrt(3)/2)`, reports sixty-one faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of sixty-two lenses. Add the arcs centered at `(0, 61*sqrt(3))` and `(1, 61*sqrt(3))`, from `(0.5, 121*sqrt(3)/2)` to `(0.5, 123*sqrt(3)/2)`, to the chain of sixty-one. All sixty-two faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-sixty-one-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
