# Progress

## Last change

Branch `kernel/sketch-boolean-union`. PR: https://github.com/eric-jusung/opencad/pull/56 (base `kernel/sketch-boolean-hole`).

`cad_sketch_boolean_2d` union keeps each loop when the squares do not meet. A 10 mm square at the origin union a 2 mm square at `(20, 20)` keeps the edge from `(0, 0)` to `(10, 0)` and the edge from `(20, 20)` to `(22, 20)`. Sorting both outlines around one centroid drops those edges.

Test: `kernel-zig/tests/test_sketch_boolean.zig` (4 passed).

## Next action

`cad_op_loft_wires` ignores `continuity`. Two identical 2 mm squares are ruled, so every vertex sits at z = 0 or z = 1. When continuity is 1, insert a ring at z = 0.5 whose x exceeds 2.2. Continuity 0 still has no vertex with z between 0.2 and 0.8. Keep it on its own branch stacked on `kernel/sketch-boolean-union`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
