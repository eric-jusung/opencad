# Progress

## Last change

Branch `kernel/sketch-region-sixty-chain`. PR: https://github.com/eric-jusung/opencad/pull/187 (base `kernel/sketch-region-fifty-nine-chain`).

`cad_sketch_extract_regions` keeps a chain of sixty lenses. The chain of fifty-nine, plus the arcs centered at `(0, 59*sqrt(3))` and `(1, 59*sqrt(3))`, from `(0.5, 117*sqrt(3)/2)` to `(0.5, 119*sqrt(3)/2)`, reports sixty faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of sixty-one lenses. Add the arcs centered at `(0, 60*sqrt(3))` and `(1, 60*sqrt(3))`, from `(0.5, 119*sqrt(3)/2)` to `(0.5, 121*sqrt(3)/2)`, to the chain of sixty. All sixty-one faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-sixty-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
