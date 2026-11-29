# Progress

## Last change

Branch `kernel/sketch-region-eighty-five-chain`. PR: https://github.com/eric-jusung/opencad/pull/212 (base `kernel/sketch-region-eighty-four-chain`).

`cad_sketch_extract_regions` keeps a chain of eighty-five lenses. The chain of eighty-four, plus the arcs centered at `(0, 84*sqrt(3))` and `(1, 84*sqrt(3))`, from `(0.5, 167*sqrt(3)/2)` to `(0.5, 169*sqrt(3)/2)`, reports eighty-five faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of eighty-six lenses. Add the arcs centered at `(0, 85*sqrt(3))` and `(1, 85*sqrt(3))`, from `(0.5, 169*sqrt(3)/2)` to `(0.5, 171*sqrt(3)/2)`, to the chain of eighty-five. All eighty-six faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eighty-five-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
