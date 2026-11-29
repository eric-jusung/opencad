# Progress

## Last change

Branch `kernel/sketch-region-fifty-eight-chain`. PR: https://github.com/eric-jusung/opencad/pull/185 (base `kernel/sketch-region-fifty-seven-chain`).

`cad_sketch_extract_regions` keeps a chain of fifty-eight lenses. The chain of fifty-seven, plus the arcs centered at `(0, 57*sqrt(3))` and `(1, 57*sqrt(3))`, from `(0.5, 113*sqrt(3)/2)` to `(0.5, 115*sqrt(3)/2)`, reports fifty-eight faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of fifty-nine lenses. Add the arcs centered at `(0, 58*sqrt(3))` and `(1, 58*sqrt(3))`, from `(0.5, 115*sqrt(3)/2)` to `(0.5, 117*sqrt(3)/2)`, to the chain of fifty-eight. All fifty-nine faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-fifty-eight-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
