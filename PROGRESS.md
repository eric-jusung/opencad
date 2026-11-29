# Progress

## Last change

Branch `kernel/sketch-region-sixty-eight-chain`. PR: https://github.com/eric-jusung/opencad/pull/195 (base `kernel/sketch-region-sixty-seven-chain`).

`cad_sketch_extract_regions` keeps a chain of sixty-eight lenses. The chain of sixty-seven, plus the arcs centered at `(0, 67*sqrt(3))` and `(1, 67*sqrt(3))`, from `(0.5, 133*sqrt(3)/2)` to `(0.5, 135*sqrt(3)/2)`, reports sixty-eight faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of sixty-nine lenses. Add the arcs centered at `(0, 68*sqrt(3))` and `(1, 68*sqrt(3))`, from `(0.5, 135*sqrt(3)/2)` to `(0.5, 137*sqrt(3)/2)`, to the chain of sixty-eight. All sixty-nine faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-sixty-eight-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
