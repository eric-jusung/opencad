# Progress

## Last change

Branch `kernel/dag-revolve-bool`. PR: https://github.com/eric-jusung/opencad/pull/37 (base `kernel/dag-bool-mode`).

`cad_dag_evaluate` honors `bool_mode` on a revolve. `Add` unions the tube with the parent. The tube sits on z = -2..2, and the union with the upright bar reaches z = 10. The old path kept only the tube. `NewBody` still replaces the parent.

Test: `kernel-zig/tests/test_dag_revolve_bool.zig` (2 passed).

## Next action

`cad_dag_evaluate` still ignores a sketch node, so an extrude cannot use a sketch profile. Record the sketch square whose side is the distance field in the params union, and extrude that profile when the sketch is the parent. A 6 mm sketch extruded 10 mm encloses 360 mm³. The old path stays at 40 mm³. Keep it on its own branch stacked on `kernel/dag-revolve-bool`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
