# Progress

## Last change

Branch `kernel/sketch-region-seventy-eight-chain`. PR: https://github.com/eric-jusung/opencad/pull/205 (base `kernel/sketch-region-seventy-seven-chain`).

`cad_sketch_extract_regions` keeps a chain of seventy-eight lenses. The chain of seventy-seven, plus the arcs centered at `(0, 77*sqrt(3))` and `(1, 77*sqrt(3))`, from `(0.5, 153*sqrt(3)/2)` to `(0.5, 155*sqrt(3)/2)`, reports seventy-eight faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of seventy-nine lenses. Add the arcs centered at `(0, 78*sqrt(3))` and `(1, 78*sqrt(3))`, from `(0.5, 155*sqrt(3)/2)` to `(0.5, 157*sqrt(3)/2)`, to the chain of seventy-eight. All seventy-nine faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-seventy-eight-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
