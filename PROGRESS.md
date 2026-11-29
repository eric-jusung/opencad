# Progress

## Last change

Branch `kernel/sketch-region-circle`. PR: https://github.com/eric-jusung/opencad/pull/72 (base `kernel/sketch-region-island`).

`cad_sketch_extract_regions` turns a full-circle arc into a region. An arc of radius 1 whose start and end are the same point, with no lines, is one outer region of area pi.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` does not see one circle inside another. A radius-1 arc and a radius-2 arc with the same center both have `is_outer` 1. The inner circle should be a hole: `is_outer` 0 and area pi, while the outer circle stays area `4 * pi` and `is_outer` 1. Keep it on its own branch stacked on `kernel/sketch-region-circle`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
