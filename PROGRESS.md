# Progress

## Last change

Branch `kernel/sketch-region-split-chord`. PR: https://github.com/eric-jusung/opencad/pull/104 (base `kernel/sketch-region-long-chord`).

`cad_sketch_extract_regions` keeps a partial arc when collinear lines together contain its chord. An arc of radius 1 from `(1, 0)` to `(0, 1)`, a line from `(2, -1)` to `(0.5, 0.5)`, and a line from `(0.5, 0.5)` to `(-1, 2)` report one face of area pi/4 - 1/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` skips arcs that meet only each other. Three arcs of radius 1 on the points `(0, 0)`, `(1, 0)`, and `(0.5, sqrt(3)/2)`, each centered at one point and ending at the other two, report no region. They should report one face of area 0.5 * (pi - sqrt(3)). Keep it on its own branch stacked on `kernel/sketch-region-split-chord`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
