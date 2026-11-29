# Progress

## Last change

Branch `kernel/dag-shell`. PR: https://github.com/eric-jusung/opencad/pull/31 (base `kernel/dag-chamfer`).

`cad_dag_evaluate` hollows the parent by the shell thickness. An inward wall of 0.3 mm on the 40 mm³ bar leaves about 22 mm³, keeps the outer corner, and adds an inner corner at (0.3, -1.7, 0.3). A 0.5 mm wall leaves more material. An outward wall grows a new corner outside the original bar. The old path left the solid bar unchanged.

Test: `kernel-zig/tests/test_dag_shell.zig` (2 passed).

## Next action

`cad_dag_evaluate` still ignores draft nodes, so the angle never tilts a face of the parent. Tilt a face of that solid, with a test that the upright solid fails. Keep it on its own branch stacked on `kernel/dag-shell`. Do not merge `main`.
