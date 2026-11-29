# Progress

## Last change

Branch `kernel/dag-revolve`. PR: https://github.com/eric-jusung/opencad/pull/24 (base `kernel/dag-extrude-dir`).

`cad_dag_evaluate` revolves the default profile, from radius 5 to 8 and height -2 to 2, around the feature axis. A full turn about an axis through z = 10 stands from z = 8 to z = 12 and reaches radius 8. The same profile about +X is 4 mm along x and 16 mm across. A half turn leaves the negative-x side open. The old path was a radius-1, height-2 cylinder.

Test: `kernel-zig/tests/test_dag_revolve.zig` (2 passed).

## Next action

`cad_dag_evaluate` still ignores boolean nodes, so a union leaves the previous solid unchanged. Combine the parent solid and the tool, with a test that the unchanged solid fails. Keep it on its own branch stacked on `kernel/dag-revolve`. Do not merge `main`.
