# Progress

## Last change

Branch `kernel/sketch-chamfer-line`. PR: https://github.com/eric-jusung/opencad/pull/65 (base `kernel/sketch-chamfer-tangents`).

`cad_sketch_chamfer_2d` adds the segment that joins the two setbacks. A distance-3 chamfer of `(0, 10)-(0, 0)` and `(0, 0)-(10, 0)` grows the line count from 2 to 3 and includes a line from `(0, 3)` to `(3, 0)`.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` ignores the caller's geometry and measures a hardcoded 10 by 10 square, so every four-line loop reports area 100. A bound point table for a 4 by 6 rectangle should report area 24. With no table bound, the existing call still reports 100. The C function does not receive points, so bind them beside the call. Keep it on its own branch stacked on `kernel/sketch-chamfer-line`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
