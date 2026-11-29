# Progress

## Last change

Branch `kernel/sketch-boolean-hole`. PR: https://github.com/eric-jusung/opencad/pull/55 (base `kernel/dag-shell-bottom`).

`cad_sketch_boolean_2d` subtract keeps the cutter loop when the cutter sits inside the subject. A 10 mm square minus a 2 mm square keeps the edge from `(0, 0)` to `(10, 0)` and the edge from `(4, 4)` to `(6, 4)`. The previous result had only the subject's corners.

Test: `kernel-zig/tests/test_sketch_boolean.zig` (3 passed).

## Next action

`cad_sketch_boolean_2d` union of two disjoint squares sorts both outlines around one centroid and drops the original edges. A 10 mm square at the origin union a 2 mm square at `(20, 20)` should keep the edge from `(0, 0)` to `(10, 0)` and the edge from `(20, 20)` to `(22, 20)`. Keep it on its own branch stacked on `kernel/sketch-boolean-hole`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
