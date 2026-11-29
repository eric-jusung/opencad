# Progress

## Last change

Branch `kernel/sketch-region-thirty-five-chain`. PR: https://github.com/eric-jusung/opencad/pull/162 (base `kernel/sketch-region-thirty-four-chain`).

`cad_sketch_extract_regions` keeps a chain of thirty-five lenses. The chain of thirty-four, plus the arcs centered at `(0, 34*sqrt(3))` and `(1, 34*sqrt(3))`, from `(0.5, 67*sqrt(3)/2)` to `(0.5, 69*sqrt(3)/2)`, reports thirty-five faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of thirty-six lenses. Add the arcs centered at `(0, 35*sqrt(3))` and `(1, 35*sqrt(3))`, from `(0.5, 69*sqrt(3)/2)` to `(0.5, 71*sqrt(3)/2)`, to the chain of thirty-five. All thirty-six faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-thirty-five-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
