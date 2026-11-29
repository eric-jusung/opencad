# Progress

## Last change

Branch `kernel/dag-revolve-datum-sketch`. PR: https://github.com/eric-jusung/opencad/pull/40 (base `kernel/dag-revolve-sketch`).

`cad_dag_evaluate` uses a sketch on any revolve parent. A datum through z = 10 and a 6 mm sketch on the next parent stand from z = 10 to 16 inside radius 6. The old path kept the annulus on that datum, from z = 8 to 12 and out to radius 8.

Test: `kernel-zig/tests/test_dag_revolve_sketch.zig` (2 passed).

## Next action

An extrude still reads a sketch only from the first parent. An `Add` extrude whose first parent is a solid and whose second parent is a 6 mm sketch should extrude that square and union it with the solid. The old path keeps the 2 mm square, so the union stays near 40 mm³ instead of the 6 mm square's 360 mm³. Keep it on its own branch stacked on `kernel/dag-revolve-datum-sketch`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
