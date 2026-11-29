# Progress

## Last change

Branch `kernel/sketch-region-thirty-one-chain`. PR: https://github.com/eric-jusung/opencad/pull/158 (base `kernel/sketch-region-thirty-chain`).

`cad_sketch_extract_regions` keeps a chain of thirty-one lenses. The chain of thirty, plus the arcs centered at `(0, 30*sqrt(3))` and `(1, 30*sqrt(3))`, from `(0.5, 59*sqrt(3)/2)` to `(0.5, 61*sqrt(3)/2)`, reports thirty-one faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of thirty-two lenses. Add the arcs centered at `(0, 31*sqrt(3))` and `(1, 31*sqrt(3))`, from `(0.5, 61*sqrt(3)/2)` to `(0.5, 63*sqrt(3)/2)`, to the chain of thirty-one. All thirty-two faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-thirty-one-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
