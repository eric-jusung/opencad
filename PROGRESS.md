# Progress

## Last change

Branch `kernel/sketch-region-diameter`. PR: https://github.com/eric-jusung/opencad/pull/86 (base `kernel/sketch-region-cross`).

`cad_sketch_extract_regions` splits a circle along a diameter. A radius-1 circle at the origin plus a line from `(0, -1)` to `(0, 1)` reports two faces of area pi/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only the first diameter of a circle. A second diameter from `(-1, 0)` to `(1, 0)` still leaves two faces of area pi/2. The four quadrants should each report area pi/4. Keep it on its own branch stacked on `kernel/sketch-region-diameter`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
