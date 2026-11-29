# Progress

## Last change

Branch `kernel/dag-fillet`. PR: https://github.com/eric-jusung/opencad/pull/29 (base `kernel/dag-thread`).

`cad_dag_evaluate` rounds every convex edge of the parent by the fillet radius. A 0.4 mm fillet of the 40 mm³ bar leaves about 38 mm³, and the sharp corner at (0, -2, 0) is replaced by a circular arc. A 0.2 mm fillet removes less. The old path left the sharp bar unchanged.

Test: `kernel-zig/tests/test_dag_fillet.zig` (2 passed).

## Next action

`cad_dag_evaluate` still ignores chamfer nodes, so the distance never bevels an edge of the parent. Bevel an edge of that solid, with a test that the sharp solid fails. Keep it on its own branch stacked on `kernel/dag-fillet`. Do not merge `main`.
