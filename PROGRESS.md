# Progress

## Last change

Branch `kernel/sketch-region-circle-hole`. PR: https://github.com/eric-jusung/opencad/pull/73 (base `kernel/sketch-region-circle`).

`cad_sketch_extract_regions` marks a smaller concentric circle as a hole. A radius-1 arc inside a radius-2 arc has `is_outer` 0 and area pi. The outer circle stays area `4 * pi` and `is_outer` 1.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` marks a circle as a hole when its center lies inside a polygon, even if the circle crosses the boundary. A radius-10 circle centered at `(2, 3)` on a 4 by 6 rectangle is `is_outer` 0. It should stay `is_outer` 1. A radius-0.5 circle at the same center should stay a hole, and the rectangle stays area 24. Keep it on its own branch stacked on `kernel/sketch-region-circle-hole`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
