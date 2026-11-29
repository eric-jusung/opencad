# Progress

## Last change

Branch `kernel/sketch-region-seventy-nine-chain`. PR: https://github.com/eric-jusung/opencad/pull/206 (base `kernel/sketch-region-seventy-eight-chain`).

`cad_sketch_extract_regions` keeps a chain of seventy-nine lenses. The chain of seventy-eight, plus the arcs centered at `(0, 78*sqrt(3))` and `(1, 78*sqrt(3))`, from `(0.5, 155*sqrt(3)/2)` to `(0.5, 157*sqrt(3)/2)`, reports seventy-nine faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of eighty lenses. Add the arcs centered at `(0, 79*sqrt(3))` and `(1, 79*sqrt(3))`, from `(0.5, 157*sqrt(3)/2)` to `(0.5, 159*sqrt(3)/2)`, to the chain of seventy-nine. All eighty faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-seventy-nine-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
