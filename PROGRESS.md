# Progress

## Last change

Branch `kernel/sketch-region-lens`. PR: https://github.com/eric-jusung/opencad/pull/106 (base `kernel/sketch-region-round-tri`).

`cad_sketch_extract_regions` keeps two arcs that meet only each other. Arcs of radius 1 centered at `(0, 0)` and `(1, 0)`, both running from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, report one face of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` skips a line loop closed by one arc. Lines `(0, 0)-(1, 0)`, `(2, 1)-(2, 2)`, `(2, 2)-(0, 2)`, and `(0, 2)-(0, 0)`, plus an arc of radius 1 centered at `(1, 1)` from `(1, 0)` to `(2, 1)`, report no region. They should report one face of area 3 + pi/4. Keep it on its own branch stacked on `kernel/sketch-region-lens`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
