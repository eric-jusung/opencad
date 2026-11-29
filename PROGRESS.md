# Progress

## Last change

Branch `kernel/sketch-region-forty-one-chain`. PR: https://github.com/eric-jusung/opencad/pull/168 (base `kernel/sketch-region-forty-chain`).

`cad_sketch_extract_regions` keeps a chain of forty-one lenses. The chain of forty, plus the arcs centered at `(0, 40*sqrt(3))` and `(1, 40*sqrt(3))`, from `(0.5, 79*sqrt(3)/2)` to `(0.5, 81*sqrt(3)/2)`, reports forty-one faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of forty-two lenses. Add the arcs centered at `(0, 41*sqrt(3))` and `(1, 41*sqrt(3))`, from `(0.5, 81*sqrt(3)/2)` to `(0.5, 83*sqrt(3)/2)`, to the chain of forty-one. All forty-two faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-forty-one-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
