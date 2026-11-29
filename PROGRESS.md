# Progress

## Last change

Branch `kernel/dag-boolean`. PR: https://github.com/eric-jusung/opencad/pull/25 (base `kernel/dag-revolve`).

`cad_dag_evaluate` unions and cuts the parent feature with the tool feature. A bar from z = 0 to 10 unioned with the same bar centered on the origin spans z = -5 to 10. Cutting the first bar with the second drops the enclosed volume from 40 mm³ to about 26 mm³. A missing tool returns invalid arguments. The old path left the previous solid unchanged.

Test: `kernel-zig/tests/test_dag_boolean.zig` (3 passed).

## Next action

`cad_dag_evaluate` still ignores split nodes, so the feature plane never cuts the parent solid. Split the parent with that plane, with a test that the uncut solid fails. Keep it on its own branch stacked on `kernel/dag-boolean`. Do not merge `main`.
