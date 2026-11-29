# Progress

## Last change

Branch `kernel/sketch-region-cross`. PR: https://github.com/eric-jusung/opencad/pull/85 (base `kernel/sketch-region-junction`).

`cad_sketch_extract_regions` splits two lines where they cross. Two diagonals of a 4 by 6 rectangle meet at `(2, 3)`, and the four faces each report area 6.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` leaves a circle whole when a diameter crosses it. A radius-1 circle at the origin plus a line from `(0, -1)` to `(0, 1)` reports one region of area pi. The diameter should split it into two faces of area pi/2. Keep it on its own branch stacked on `kernel/sketch-region-cross`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
