# Progress

## Last change

Branch `kernel/sketch-region-forty-two-chain`. PR: https://github.com/eric-jusung/opencad/pull/169 (base `kernel/sketch-region-forty-one-chain`).

`cad_sketch_extract_regions` keeps a chain of forty-two lenses. The chain of forty-one, plus the arcs centered at `(0, 41*sqrt(3))` and `(1, 41*sqrt(3))`, from `(0.5, 81*sqrt(3)/2)` to `(0.5, 83*sqrt(3)/2)`, reports forty-two faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of forty-three lenses. Add the arcs centered at `(0, 42*sqrt(3))` and `(1, 42*sqrt(3))`, from `(0.5, 83*sqrt(3)/2)` to `(0.5, 85*sqrt(3)/2)`, to the chain of forty-two. All forty-three faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-forty-two-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
