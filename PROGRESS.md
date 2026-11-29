# Progress

## Last change

Branch `kernel/sketch-region-seventy-seven-chain`. PR: https://github.com/eric-jusung/opencad/pull/204 (base `kernel/sketch-region-seventy-six-chain`).

`cad_sketch_extract_regions` keeps a chain of seventy-seven lenses. The chain of seventy-six, plus the arcs centered at `(0, 76*sqrt(3))` and `(1, 76*sqrt(3))`, from `(0.5, 151*sqrt(3)/2)` to `(0.5, 153*sqrt(3)/2)`, reports seventy-seven faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of seventy-eight lenses. Add the arcs centered at `(0, 77*sqrt(3))` and `(1, 77*sqrt(3))`, from `(0.5, 153*sqrt(3)/2)` to `(0.5, 155*sqrt(3)/2)`, to the chain of seventy-seven. All seventy-eight faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-seventy-seven-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
