# Progress

## Last change

Branch `kernel/dag-empty`. PR: https://github.com/eric-jusung/opencad/pull/35 (base `kernel/dag-datum-axis`).

`cad_dag_evaluate` returns invalid arguments when no feature produces a solid, and it leaves the output handle at 0. A datum-only graph and a sketch-only graph no longer become a 2×2×2 box. The old path built that box and returned success.

Test: `kernel-zig/tests/test_dag_empty.zig` (1 passed).

## Next action

`cad_dag_evaluate` still ignores `bool_mode`. An extrude with `Add` and a parent replaces the parent instead of unioning with it. Union that extrude, with a test the replacement fails. Keep it on its own branch stacked on `kernel/dag-empty`. Do not merge `main`.
