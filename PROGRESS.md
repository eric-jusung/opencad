# Progress

## Last change

Branch `kernel/sketch-region-island`. PR: https://github.com/eric-jusung/opencad/pull/71 (base `kernel/sketch-region-hole`).

`cad_sketch_extract_regions` keeps an even nesting depth outer. A 1 by 1 square from `(1.5, 1.5)` to `(2.5, 2.5)` inside a 2 by 2 hole has `is_outer` 1 and area 1. The hole stays `is_outer` 0 and the rectangle stays area 24.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` ignores arcs. A full-circle arc of radius 1 whose start and end are the same point, and no lines, reports no region. It should report one outer region of area pi. The center is the bound point named by `center_point_id`. Keep it on its own branch stacked on `kernel/sketch-region-island`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
