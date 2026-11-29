# Progress

## Last change

Branch `kernel/sketch-region-largest`. PR: https://github.com/eric-jusung/opencad/pull/82 (base `kernel/sketch-region-spur`).

`cad_sketch_extract_regions` keeps the closed path with the larger area. A shortcut from `(4, 0)` to `(0, 6)` and then back to `(0, 0)`, listed before the right side, closes a triangle of area 12. The 4 by 6 rectangle is the region, area 24.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` reports one region of area 24 when a shortcut from `(4, 0)` to `(0, 6)` splits a 4 by 6 rectangle. The shortcut divides that rectangle into two faces, each of area 12, so both faces should be reported. Keep it on its own branch stacked on `kernel/sketch-region-largest`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
