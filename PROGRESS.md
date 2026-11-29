# Progress

## Last change

Branch `kernel/sketch-region-fifty-nine-chain`. PR: https://github.com/eric-jusung/opencad/pull/186 (base `kernel/sketch-region-fifty-eight-chain`).

`cad_sketch_extract_regions` keeps a chain of fifty-nine lenses. The chain of fifty-eight, plus the arcs centered at `(0, 58*sqrt(3))` and `(1, 58*sqrt(3))`, from `(0.5, 115*sqrt(3)/2)` to `(0.5, 117*sqrt(3)/2)`, reports fifty-nine faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of sixty lenses. Add the arcs centered at `(0, 59*sqrt(3))` and `(1, 59*sqrt(3))`, from `(0.5, 117*sqrt(3)/2)` to `(0.5, 119*sqrt(3)/2)`, to the chain of fifty-nine. All sixty faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-fifty-nine-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
