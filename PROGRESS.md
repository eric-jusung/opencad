# Progress

## Last change

Branch `kernel/dag-fillet-id`. PR: https://github.com/eric-jusung/opencad/pull/52 (base `kernel/dag-chamfer-id`).

`cad_dag_evaluate` fillets the vertical edge at `(2, 0)` when the first `target_topo_ids` entry is non-zero. A 0.4 mm fillet leaves `(0, -2, 0)` and moves `(2, 0, 0)`. A zero id still fillets the minimum corner.

Test: `kernel-zig/tests/test_dag_fillet.zig` (4 passed).

## Next action

`cad_dag_evaluate` still drafts the face closest to +Y and ignores `draft_face_ids`. When the first id is non-zero, tilt the face closest to -Y instead. A 0.1 rad draft, neutral at z = 0 and pull +Z, then moves the top of that face past y = -2.5 and leaves the top's x at 2 and its max y at 0. Selecting +Y moves the top past y = 0.5 and leaves y = -2. Keep it on its own branch stacked on `kernel/dag-fillet-id`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
