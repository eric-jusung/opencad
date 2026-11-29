# Progress

## Last change

Branch `kernel/dag-datum-axis`. PR: https://github.com/eric-jusung/opencad/pull/34 (base `kernel/dag-datum`).

`cad_dag_evaluate` records a datum axis. A revolve with a zero axis uses that axis. An axis through z = 10 revolves the default profile from z = 8 to z = 12. An axis along +X makes the solid 4 mm along x and 16 mm across. The old path rejected the zero axis and ignored the datum. A missing axis returns invalid arguments.

Test: `kernel-zig/tests/test_dag_datum_axis.zig` (2 passed).

## Next action

`cad_dag_evaluate` still builds a 2×2×2 box when no feature produces a solid. A datum-only graph should not invent that box. Return invalid arguments instead, with a test that the box fails. Keep it on its own branch stacked on `kernel/dag-datum-axis`. Do not merge `main`.
