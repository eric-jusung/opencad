# Progress

## Last change

Branch `kernel/dag-split`. PR: https://github.com/eric-jusung/opencad/pull/26 (base `kernel/dag-boolean`).

`cad_dag_evaluate` cuts the parent solid with the feature plane and keeps the half-space the normal points into. A bar from z = 0 to 10 cut at z = 5 along +Z keeps z = 5 to 10, about 20 mm³. A plane at z = 100 keeps an empty solid. The old path left the whole bar in place.

Test: `kernel-zig/tests/test_dag_split.zig` (3 passed).

## Next action

`cad_dag_evaluate` still ignores hole nodes, so the hole position and diameter never cut the parent. Cut the parent with that hole, with a test that the uncut solid fails. Keep it on its own branch stacked on `kernel/dag-split`. Do not merge `main`.
