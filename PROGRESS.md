# Progress

## Last change

Branch `kernel/sketch-fillet-tangents`. PR: https://github.com/eric-jusung/opencad/pull/62 (base `kernel/sketch-trim-arc`).

`cad_sketch_fillet_2d` keeps both tangent points of a shared corner. A radius-2 fillet of `(0, 10)-(0, 0)` and `(0, 0)-(10, 0)` leaves a point at `(0, 2)` and a point at `(2, 0)`.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_fillet_2d` still discards the fillet center. A radius-2 fillet of `(0, 10)-(0, 0)` and `(0, 0)-(10, 0)` should also leave a point at `(2, 2)`, and the arc's center id should name that point. The center id is `999002` and no point is there. The point table now has exactly four entries, so give it one more spare slot before writing the center. Keep it on its own branch stacked on `kernel/sketch-fillet-tangents`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
