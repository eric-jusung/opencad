# Progress

## Last change

Branch `kernel/sketch-region-eighty-chain`. PR: https://github.com/eric-jusung/opencad/pull/207 (base `kernel/sketch-region-seventy-nine-chain`).

`cad_sketch_extract_regions` keeps a chain of eighty lenses. The chain of seventy-nine, plus the arcs centered at `(0, 79*sqrt(3))` and `(1, 79*sqrt(3))`, from `(0.5, 157*sqrt(3)/2)` to `(0.5, 159*sqrt(3)/2)`, reports eighty faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of eighty-one lenses. Add the arcs centered at `(0, 80*sqrt(3))` and `(1, 80*sqrt(3))`, from `(0.5, 159*sqrt(3)/2)` to `(0.5, 161*sqrt(3)/2)`, to the chain of eighty. All eighty-one faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eighty-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
