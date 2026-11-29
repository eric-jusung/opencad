# Progress

## Last change

Branch `kernel/sketch-trim-arc`. PR: https://github.com/eric-jusung/opencad/pull/61 (base `kernel/sketch-trim-click`).

`cad_sketch_trim_curve` shortens an arc to the click when the point table is bound. A unit quarter-circle from `(1, 0)` to `(0, 1)` clicked at `(0.5, sqrt(3)/2)` stays one arc and its end moves to that point.

Test: `kernel-zig/tests/test_sketch_trim.zig` (4 passed).

## Next action

`cad_sketch_fillet_2d` writes both tangent points into the shared corner, so only the second tangent survives. A radius-2 fillet of `(0, 10)-(0, 0)` and `(0, 0)-(10, 0)` should leave a point at `(0, 2)` and a point at `(2, 0)`. The current corner ends at `(2, 0)` and nothing stays at `(0, 2)`. The existing fillet test allocates exactly three points, so give that array one spare slot before writing a new point. Keep it on its own branch stacked on `kernel/sketch-trim-arc`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
