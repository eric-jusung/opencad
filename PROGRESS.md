# Progress

## Last change

Branch `kernel/sketch-region-arc-segment`. PR: https://github.com/eric-jusung/opencad/pull/100 (base `kernel/sketch-region-flank-chords`).

`cad_sketch_extract_regions` keeps a partial arc closed by its chord. An arc of radius 1 from `(1, 0)` to `(0, 1)` plus that chord reports one face of area pi/4 - 1/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` skips a partial arc closed by two radii. An arc of radius 1 from `(1, 0)` to `(0, 1)` plus the lines from the center to each end reports no region. It should report one face of area pi/4. Keep it on its own branch stacked on `kernel/sketch-region-arc-segment`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
