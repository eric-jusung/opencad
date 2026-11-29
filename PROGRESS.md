# Progress

## Last change

Branch `kernel/sketch-region-thirty-four-chain`. PR: https://github.com/eric-jusung/opencad/pull/161 (base `kernel/sketch-region-thirty-three-chain`).

`cad_sketch_extract_regions` keeps a chain of thirty-four lenses. The chain of thirty-three, plus the arcs centered at `(0, 33*sqrt(3))` and `(1, 33*sqrt(3))`, from `(0.5, 65*sqrt(3)/2)` to `(0.5, 67*sqrt(3)/2)`, reports thirty-four faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of thirty-five lenses. Add the arcs centered at `(0, 34*sqrt(3))` and `(1, 34*sqrt(3))`, from `(0.5, 67*sqrt(3)/2)` to `(0.5, 69*sqrt(3)/2)`, to the chain of thirty-four. All thirty-five faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-thirty-four-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
