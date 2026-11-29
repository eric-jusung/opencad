# Progress

## Last change

Branch `kernel/sketch-region-eighty-six-chain`. PR: https://github.com/eric-jusung/opencad/pull/213 (base `kernel/sketch-region-eighty-five-chain`).

`cad_sketch_extract_regions` keeps a chain of eighty-six lenses. The chain of eighty-five, plus the arcs centered at `(0, 85*sqrt(3))` and `(1, 85*sqrt(3))`, from `(0.5, 169*sqrt(3)/2)` to `(0.5, 171*sqrt(3)/2)`, reports eighty-six faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of eighty-seven lenses. Add the arcs centered at `(0, 86*sqrt(3))` and `(1, 86*sqrt(3))`, from `(0.5, 171*sqrt(3)/2)` to `(0.5, 173*sqrt(3)/2)`, to the chain of eighty-six. All eighty-seven faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eighty-six-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
