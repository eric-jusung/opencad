# Progress

## Last change

Branch `kernel/sketch-region-junction`. PR: https://github.com/eric-jusung/opencad/pull/84 (base `kernel/sketch-region-faces`).

`cad_sketch_extract_regions` splits an edge where another line ends in its interior. A line from `(2, 0)` to `(2, 6)` meets the middle of a 4 by 6 rectangle, and the two faces each report area 12.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` leaves crossing diagonals unsplit. Two diagonals of a 4 by 6 rectangle cross at `(2, 3)`, and that point is not a vertex, so the four faces of area 6 are missing. Splitting both diagonals there should report those four faces. Keep it on its own branch stacked on `kernel/sketch-region-junction`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
