# Progress

## Last change

Branch `kernel/dag-bool-mode`. PR: https://github.com/eric-jusung/opencad/pull/36 (base `kernel/dag-empty`).

`cad_dag_evaluate` honors `bool_mode` on an extrude. `Add` unions the new solid with the parent, `Cut` subtracts it, and `Intersect` keeps the overlap. `NewBody` still replaces the parent. An added bar along +X keeps the parent's 10 mm height. The old path kept only the new bar, which is 2 mm tall.

Test: `kernel-zig/tests/test_dag_bool_mode.zig` (2 passed).

## Next action

`cad_dag_evaluate` still ignores `bool_mode` on a revolve. A revolve with `Add` and a parent replaces the parent instead of unioning with it. Union that revolve, with a test the replacement fails. Keep it on its own branch stacked on `kernel/dag-bool-mode`. Do not merge `main`.
