# Progress

## Last change

Branch `kernel/dag-thread`. PR: https://github.com/eric-jusung/opencad/pull/28 (base `kernel/dag-hole`).

`cad_dag_evaluate` cuts a helical groove when the thread is modeled. A diameter-1 thread about the center of the 40 mm³ bar leaves about 36 mm³. A thread whose axis misses the bar leaves the bar. The old path left every bar unchanged.

Test: `kernel-zig/tests/test_dag_thread.zig` (3 passed).

## Next action

`cad_dag_evaluate` still ignores fillet nodes, so the radius never rounds the parent solid. Round an edge of that solid, with a test that the unrounded solid fails. Keep it on its own branch stacked on `kernel/dag-thread`. Do not merge `main`.
