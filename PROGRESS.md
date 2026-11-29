# Progress

## Last change

Branch `kernel/dag-draft-face`. PR: https://github.com/eric-jusung/opencad/pull/48 (base `kernel/dag-shell-rim`).

`cad_dag_evaluate` tilts only the face closest to +Y when `draft_face_count` is greater than zero. A 0.1 rad draft, neutral at z = 0 and pull +Z, moves that face's top past y = 0.5 and leaves the top's x at 2. Drafting every side face pushes the top to about x = 3.

Test: `kernel-zig/tests/test_dag_draft.zig` (3 passed).

## Next action

`cad_dag_evaluate` still fillets every convex edge and ignores `target_topo_count`. When the count is greater than zero, fillet only the vertical edge at `(0, -2)`. A 0.4 mm fillet then leaves the opposite corner `(2, 0, 0)` in place and moves `(0, -2, 0)`. Filleting every edge moves `(2, 0, 0)` as well. Keep it on its own branch stacked on `kernel/dag-draft-face`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
