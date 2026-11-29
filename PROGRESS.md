# Progress

## Last change

Branch `kernel/dag-sketch`. PR: https://github.com/eric-jusung/opencad/pull/38 (base `kernel/dag-revolve-bool`).

`cad_dag_evaluate` records a sketch as a square. The side length is the distance field in the feature-params union. An extrude whose parent is that sketch uses the square. A 6 mm sketch extruded 10 mm encloses 360 mm³ and spans 6 mm in x and y. The old path kept the 2 mm square, 40 mm³.

Test: `kernel-zig/tests/test_dag_sketch.zig` (2 passed).

## Next action

`cad_dag_evaluate` still revolves the fixed annulus when the parent is a sketch. Revolve that square, with profile x as radius and y as height. A 6 mm sketch revolved a full turn spans 6 mm along the axis and stays inside radius 7. The fixed annulus spans 4 mm and reaches radius 8. Keep it on its own branch stacked on `kernel/dag-sketch`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
