# Progress

## Last change

Branch `kernel/sketch-region-quadrants`. PR: https://github.com/eric-jusung/opencad/pull/87 (base `kernel/sketch-region-diameter`).

`cad_sketch_extract_regions` splits a circle along every diameter. A radius-1 circle at the origin with diameters from `(0, -1)` to `(0, 1)` and from `(-1, 0)` to `(1, 0)` reports four faces of area pi/4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` ignores a chord that misses the center. A line from `(1, 0)` to `(0, 1)` on a radius-1 circle leaves one region of area pi. The chord should split it into a face of area pi/4 - 1/2 and a face of area 3*pi/4 + 1/2. Keep it on its own branch stacked on `kernel/sketch-region-quadrants`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
