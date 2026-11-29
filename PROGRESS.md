# Progress

## Last change

Branch `kernel/sketch-region-hole`. PR: https://github.com/eric-jusung/opencad/pull/70 (base `kernel/sketch-region-loops`).

`cad_sketch_extract_regions` marks a loop inside another loop as a hole. A 2 by 2 square from `(1, 1)` to `(3, 3)` inside a 4 by 6 rectangle has `is_outer` 0, and the rectangle stays area 24.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` treats every contained loop as a hole. A 1 by 1 square from `(1.5, 1.5)` to `(2.5, 2.5)` inside that 2 by 2 hole is also `is_outer` 0. It sits in the hole, so it should be an island: `is_outer` 1, area 1, while the hole stays `is_outer` 0 and the rectangle stays area 24. Keep it on its own branch stacked on `kernel/sketch-region-hole`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
