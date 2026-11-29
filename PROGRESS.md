# Progress

## Last change

Branch `kernel/sketch-region-circle-fit`. PR: https://github.com/eric-jusung/opencad/pull/74 (base `kernel/sketch-region-circle-hole`).

`cad_sketch_extract_regions` keeps a circle outer when the disk crosses a polygon. A radius-10 circle centered at `(2, 3)` on a 4 by 6 rectangle stays `is_outer` 1. The rectangle fits in that disk, so it is the hole and its area stays 24. A radius-0.5 circle at the same center stays a hole.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` still turns a construction circle into a region. A full-circle arc of radius 1 with `is_construction` 1 reports area pi. It should report no region. A non-construction circle of radius 1 still reports one outer region of area pi. Keep it on its own branch stacked on `kernel/sketch-region-circle-fit`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
