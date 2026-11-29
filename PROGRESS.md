# Progress

## Last change

Branch `kernel/sketch-fillet-center`. PR: https://github.com/eric-jusung/opencad/pull/63 (base `kernel/sketch-fillet-tangents`).

`cad_sketch_fillet_2d` stores the fillet center. A radius-2 fillet of `(0, 10)-(0, 0)` and `(0, 0)-(10, 0)` leaves a point at `(2, 2)`, and the arc's center id names that point.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_chamfer_2d` writes both setbacks into the shared corner, so a distance-3 chamfer of `(0, 10)-(0, 0)` and `(0, 0)-(10, 0)` leaves the corner at `(0, 0)`. It should leave a point at `(0, 3)` and a point at `(3, 0)`. Give the point table one spare slot before writing the second setback. Keep it on its own branch stacked on `kernel/sketch-fillet-center`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
