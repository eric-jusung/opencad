# Progress

## Last change

Branch `kernel/sketch-region-faces`. PR: https://github.com/eric-jusung/opencad/pull/83 (base `kernel/sketch-region-largest`).

`cad_sketch_extract_regions` reports each bounded face. A shortcut from `(4, 0)` to `(0, 6)` splits a 4 by 6 rectangle into two faces, and both report area 12.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` leaves a 4 by 6 rectangle whole when a line from `(2, 0)` to `(2, 6)` meets the boundary in the middle of an edge. The junction is not a vertex, so the rectangle stays area 24. Splitting those edges should report two faces of area 12. Keep it on its own branch stacked on `kernel/sketch-region-faces`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
