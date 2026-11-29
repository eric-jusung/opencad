# Progress

## Last change

Branch `kernel/sketch-region-arc-pie`. PR: https://github.com/eric-jusung/opencad/pull/102 (base `kernel/sketch-region-arc-sector`).

`cad_sketch_extract_regions` keeps both pieces when a partial arc has its chord and its two radii. An arc of radius 1 from `(1, 0)` to `(0, 1)` with the chord and both radii reports the segment of area pi/4 - 1/2 and the triangle of area 1/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` misses a chord that continues past the arc. An arc of radius 1 from `(1, 0)` to `(0, 1)` and a line from `(2, -1)` to `(-1, 2)` report no region. The line contains that chord, so it should report one face of area pi/4 - 1/2. Keep it on its own branch stacked on `kernel/sketch-region-arc-pie`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
