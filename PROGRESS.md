# Progress

## Last change

Branch `kernel/sketch-region-long-chord`. PR: https://github.com/eric-jusung/opencad/pull/103 (base `kernel/sketch-region-arc-pie`).

`cad_sketch_extract_regions` keeps a partial arc when a longer line contains its chord. An arc of radius 1 from `(1, 0)` to `(0, 1)` and a line from `(2, -1)` to `(-1, 2)` report one face of area pi/4 - 1/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` misses a chord split across two collinear lines. An arc of radius 1 from `(1, 0)` to `(0, 1)`, a line from `(2, -1)` to `(0.5, 0.5)`, and a line from `(0.5, 0.5)` to `(-1, 2)` report no region. Together the lines contain that chord, so they should report one face of area pi/4 - 1/2. Keep it on its own branch stacked on `kernel/sketch-region-long-chord`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
