# Progress

## Last change

Branch `kernel/sketch-region-twelve-chain`. PR: https://github.com/eric-jusung/opencad/pull/139 (base `kernel/sketch-region-eleven-chain`).

`cad_sketch_extract_regions` keeps a chain of twelve lenses. The chain of eleven, plus the arcs centered at `(0, 11*sqrt(3))` and `(1, 11*sqrt(3))`, from `(0.5, 21*sqrt(3)/2)` to `(0.5, 23*sqrt(3)/2)`, reports twelve faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of thirteen lenses. Add the arcs centered at `(0, 12*sqrt(3))` and `(1, 12*sqrt(3))`, from `(0.5, 23*sqrt(3)/2)` to `(0.5, 25*sqrt(3)/2)`, to the chain of twelve. All thirteen faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-twelve-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
