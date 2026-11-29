# Progress

## Last change

Branch `kernel/sketch-region-spur`. PR: https://github.com/eric-jusung/opencad/pull/81 (base `kernel/sketch-region-corner-meet`).

`cad_sketch_extract_regions` keeps a closed chain when an earlier line from the same corner does not close. A spur from `(4, 0)` to `(5, 0)` listed before the right side of a 4 by 6 rectangle leaves the rectangle at area 24.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps the first closed path. A shortcut from `(4, 0)` to `(0, 6)` and then back to `(0, 0)`, listed before the right side, closes a triangle of area 12. The 4 by 6 rectangle is the larger closed path and should be the region, area 24. Keep it on its own branch stacked on `kernel/sketch-region-spur`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
