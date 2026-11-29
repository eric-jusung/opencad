# Progress

## Last change

Branch `kernel/sketch-region-ten-chain`. PR: https://github.com/eric-jusung/opencad/pull/137 (base `kernel/sketch-region-nine-chain`).

`cad_sketch_extract_regions` keeps a chain of ten lenses. The chain of nine, plus the arcs centered at `(0, 9*sqrt(3))` and `(1, 9*sqrt(3))`, from `(0.5, 17*sqrt(3)/2)` to `(0.5, 19*sqrt(3)/2)`, reports ten faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of eleven lenses. Add the arcs centered at `(0, 10*sqrt(3))` and `(1, 10*sqrt(3))`, from `(0.5, 19*sqrt(3)/2)` to `(0.5, 21*sqrt(3)/2)`, to the chain of ten. All eleven faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-ten-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
