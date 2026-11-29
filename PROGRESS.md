# Progress

## Last change

Branch `kernel/sketch-region-twenty-seven-chain`. PR: https://github.com/eric-jusung/opencad/pull/154 (base `kernel/sketch-region-twenty-six-chain`).

`cad_sketch_extract_regions` keeps a chain of twenty-seven lenses. The chain of twenty-six, plus the arcs centered at `(0, 26*sqrt(3))` and `(1, 26*sqrt(3))`, from `(0.5, 51*sqrt(3)/2)` to `(0.5, 53*sqrt(3)/2)`, reports twenty-seven faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of twenty-eight lenses. Add the arcs centered at `(0, 27*sqrt(3))` and `(1, 27*sqrt(3))`, from `(0.5, 53*sqrt(3)/2)` to `(0.5, 55*sqrt(3)/2)`, to the chain of twenty-seven. All twenty-eight faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-twenty-seven-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
