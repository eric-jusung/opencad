# Progress

## Last change

Branch `kernel/dag-draft`. PR: https://github.com/eric-jusung/opencad/pull/32 (base `kernel/dag-shell`).

`cad_dag_evaluate` tilts side faces about the neutral plane along the pull direction. A 0.1 rad draft of the 40 mm³ bar, neutral at z = 0 and pull +Z, keeps the bottom at x = 2 and moves the top to about x = 3. The enclosed volume is about 94 mm³. A steeper angle moves the top farther. The old path left the upright bar unchanged.

Test: `kernel-zig/tests/test_dag_draft.zig` (2 passed).

## Next action

`cad_dag_evaluate` still ignores datum nodes, so a later feature cannot use a datum plane. Record that plane, with a test that a missing datum fails. Keep it on its own branch stacked on `kernel/dag-draft`. Do not merge `main`.
