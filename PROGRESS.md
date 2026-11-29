# Progress

## Last change

Branch `kernel/dag-hole`. PR: https://github.com/eric-jusung/opencad/pull/27 (base `kernel/dag-split`).

`cad_dag_evaluate` cuts the parent with the hole wizard. A 1 mm hole through the center of the 40 mm³ bar leaves between 28 mm³ and 36 mm³. A hole outside the bar leaves the 40 mm³ bar. The old path left every bar unchanged.

Test: `kernel-zig/tests/test_dag_hole.zig` (3 passed).

## Next action

`cad_dag_evaluate` still ignores thread nodes, so a modeled thread never cuts the parent. Cut the parent with that thread, with a test that the uncut solid fails. Keep it on its own branch stacked on `kernel/dag-hole`. Do not merge `main`.
