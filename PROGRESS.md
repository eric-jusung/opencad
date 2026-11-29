# Progress

## Last change

Branch `kernel/sketch-chamfer-tangents`. PR: https://github.com/eric-jusung/opencad/pull/64 (base `kernel/sketch-fillet-center`).

`cad_sketch_chamfer_2d` keeps both setbacks of a shared corner. A distance-3 chamfer of `(0, 10)-(0, 0)` and `(0, 0)-(10, 0)` leaves a point at `(0, 3)` and a point at `(3, 0)`.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_chamfer_2d` does not add the segment that joins the two setbacks. A distance-3 chamfer of `(0, 10)-(0, 0)` and `(0, 0)-(10, 0)` should add a line from `(0, 3)` to `(3, 0)` and grow the line count from 2 to 3. The line table has exactly two entries, so give it one spare slot before writing that line. Keep it on its own branch stacked on `kernel/sketch-chamfer-tangents`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
