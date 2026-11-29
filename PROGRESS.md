# Progress

## Last change

Branch `kernel/dag-datum`. PR: https://github.com/eric-jusung/opencad/pull/33 (base `kernel/dag-draft`).

`cad_dag_evaluate` records a datum plane, shifted by `offset_distance` along its normal. A draft with no neutral normal uses that plane as the second parent. A datum at z = 5 makes a 0.1 rad draft pull the bottom of the 40 mm³ bar in to about x = 1.5 and the top out to about x = 2.5. The old path ignored the datum. A missing datum returns invalid arguments.

Test: `kernel-zig/tests/test_dag_datum.zig` (2 passed).

## Next action

`cad_dag_evaluate` still ignores datum axes, so a later revolve cannot use a datum axis. Record that axis, with a test that a missing axis fails. Keep it on its own branch stacked on `kernel/dag-datum`. Do not merge `main`.
