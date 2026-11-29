# Progress

## Last change

Branch `kernel/sketch-region-eighteen-chain`. PR: https://github.com/eric-jusung/opencad/pull/145 (base `kernel/sketch-region-seventeen-chain`).

`cad_sketch_extract_regions` keeps a chain of eighteen lenses. The chain of seventeen, plus the arcs centered at `(0, 17*sqrt(3))` and `(1, 17*sqrt(3))`, from `(0.5, 33*sqrt(3)/2)` to `(0.5, 35*sqrt(3)/2)`, reports eighteen faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of nineteen lenses. Add the arcs centered at `(0, 18*sqrt(3))` and `(1, 18*sqrt(3))`, from `(0.5, 35*sqrt(3)/2)` to `(0.5, 37*sqrt(3)/2)`, to the chain of eighteen. All nineteen faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eighteen-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
