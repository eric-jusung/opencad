# Progress

## Last change

Branch `kernel/sketch-region-eighty-four-chain`. PR: https://github.com/eric-jusung/opencad/pull/211 (base `kernel/sketch-region-eighty-three-chain`).

`cad_sketch_extract_regions` keeps a chain of eighty-four lenses. The chain of eighty-three, plus the arcs centered at `(0, 83*sqrt(3))` and `(1, 83*sqrt(3))`, from `(0.5, 165*sqrt(3)/2)` to `(0.5, 167*sqrt(3)/2)`, reports eighty-four faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of eighty-five lenses. Add the arcs centered at `(0, 84*sqrt(3))` and `(1, 84*sqrt(3))`, from `(0.5, 167*sqrt(3)/2)` to `(0.5, 169*sqrt(3)/2)`, to the chain of eighty-four. All eighty-five faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-eighty-four-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
