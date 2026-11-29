# Progress

## Last change

Branch `kernel/sketch-region-arc-sector`. PR: https://github.com/eric-jusung/opencad/pull/101 (base `kernel/sketch-region-arc-segment`).

`cad_sketch_extract_regions` keeps a partial arc closed by two radii. An arc of radius 1 from `(1, 0)` to `(0, 1)` plus the lines from the center to each end reports one face of area pi/4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only the segment when a partial arc has both its chord and its two radii. An arc of radius 1 from `(1, 0)` to `(0, 1)` with the chord and both radii reports one face of area pi/4 - 1/2. It should report two faces: that segment and the triangle of area 1/2. Keep it on its own branch stacked on `kernel/sketch-region-arc-sector`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
