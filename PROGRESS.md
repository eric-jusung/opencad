# Progress

## Last change

Branch `kernel/dag-chamfer`. PR: https://github.com/eric-jusung/opencad/pull/30 (base `kernel/dag-fillet`).

`cad_dag_evaluate` bevels every convex edge of the parent by the chamfer distance. A 0.4 mm chamfer of the 40 mm³ bar cuts the sharp corner and leaves the flat point (0.2, -1.8, 5). That point is not on the circular fillet of the same size. A 0.2 mm chamfer removes less. The old path left the sharp bar unchanged.

Test: `kernel-zig/tests/test_dag_chamfer.zig` (2 passed).

## Next action

`cad_dag_evaluate` still ignores shell nodes, so the thickness never hollows the parent. Hollow that solid, with a test that the solid bar fails. Keep it on its own branch stacked on `kernel/dag-chamfer`. Do not merge `main`.
