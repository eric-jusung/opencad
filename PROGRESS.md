# Progress

## Last change

Branch `kernel/dag-revolve-sketch`. PR: https://github.com/eric-jusung/opencad/pull/39 (base `kernel/dag-sketch`).

`cad_dag_evaluate` revolves a parent sketch when the revolve already names an axis. Profile x is the radius and y is the height. A 6 mm square becomes a cylinder 6 mm tall inside radius 6. The old path kept the annulus, which is 4 mm tall and reaches radius 8.

Test: `kernel-zig/tests/test_dag_revolve_sketch.zig` (1 passed).

## Next action

A revolve whose axis comes from a datum still ignores a sketch on the second parent and keeps the annulus. Use that sketch. A datum through z = 10 and a 6 mm sketch should stand from z = 10 to 16 and stay inside radius 7. The annulus on that datum stands from z = 8 to 12 and reaches radius 8. Keep it on its own branch stacked on `kernel/dag-revolve-sketch`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
