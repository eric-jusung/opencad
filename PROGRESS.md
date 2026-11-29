# Progress

## Last change

Branch `kernel/sketch-region-fifty-one-chain`. PR: https://github.com/eric-jusung/opencad/pull/178 (base `kernel/sketch-region-fifty-chain`).

`cad_sketch_extract_regions` keeps a chain of fifty-one lenses. The chain of fifty, plus the arcs centered at `(0, 50*sqrt(3))` and `(1, 50*sqrt(3))`, from `(0.5, 99*sqrt(3)/2)` to `(0.5, 101*sqrt(3)/2)`, reports fifty-one faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of fifty-two lenses. Add the arcs centered at `(0, 51*sqrt(3))` and `(1, 51*sqrt(3))`, from `(0.5, 101*sqrt(3)/2)` to `(0.5, 103*sqrt(3)/2)`, to the chain of fifty-one. All fifty-two faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-fifty-one-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
