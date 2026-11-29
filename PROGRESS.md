# Progress

## Last change

Branch `kernel/sketch-region-loops`. PR: https://github.com/eric-jusung/opencad/pull/69 (base `kernel/sketch-region-reverse`).

`cad_sketch_extract_regions` emits one region per disjoint chain. A 4 by 6 rectangle followed by a separate 2 by 2 square reports areas 24 and 4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` marks every loop outer. A 2 by 2 square strictly inside a 4 by 6 rectangle, from `(1, 1)` to `(3, 3)`, is a second region with `is_outer` 1. That square should be a hole: `is_outer` 0, while the rectangle stays area 24. Keep it on its own branch stacked on `kernel/sketch-region-loops`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
