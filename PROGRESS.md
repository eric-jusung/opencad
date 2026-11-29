# Progress

## Last change

Branch `kernel/dag-extrude-sketch-add`. PR: https://github.com/eric-jusung/opencad/pull/41 (base `kernel/dag-revolve-datum-sketch`).

`cad_dag_evaluate` reads a sketch from any extrude parent. `Add` still unions with the first parent. A 6 mm sketch on the second parent, extruded 10 mm onto the 2 mm bar, encloses more than 300 mm³ and spans more than 5 mm in x. The old path kept the 2 mm square.

Test: `kernel-zig/tests/test_dag_sketch.zig` (3 passed).

## Next action

A sketch square still starts at the origin. Use the unused direction field on the sketch as the profile origin. A side-2 sketch with direction `(0, 4, 0)`, extruded along +Z, starts at x = 4. The old path starts at x = 0. Keep it on its own branch stacked on `kernel/dag-extrude-sketch-add`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
