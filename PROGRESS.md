# Progress

## Last change

Branch `kernel/sketch-region-chord`. PR: https://github.com/eric-jusung/opencad/pull/88 (base `kernel/sketch-region-quadrants`).

`cad_sketch_extract_regions` splits a circle along a chord that misses the center. A line from `(1, 0)` to `(0, 1)` on a radius-1 circle reports a face of area pi/4 - 1/2 and a face of area 3*pi/4 + 1/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` ignores a line that crosses a circle when the endpoints are outside it. A line from `(-2, 0)` to `(2, 0)` across a radius-1 circle leaves one region of area pi. The crossings are a diameter, so the two faces should each report area pi/2. Keep it on its own branch stacked on `kernel/sketch-region-chord`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
