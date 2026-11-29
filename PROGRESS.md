# Progress

## Last change

Branch `kernel/dag-draft-id`. PR: https://github.com/eric-jusung/opencad/pull/53 (base `kernel/dag-fillet-id`).

`cad_dag_evaluate` tilts the face closest to -Y when the first `draft_face_ids` entry is non-zero. A 0.1 rad draft, neutral at z = 0 and pull +Z, moves that face's top past y = -2.5 and leaves the top's x at 2 and its max y at 0. A zero id still tilts the face closest to +Y.

Test: `kernel-zig/tests/test_dag_draft.zig` (4 passed).

## Next action

`cad_dag_evaluate` still opens the shell face closest to +Z and ignores `open_face_ids`. When the first id is non-zero, open the face closest to -Z instead. An inward 0.3 mm shell then has no triangle with all three vertices below z = 0.1, and still has a triangle on z = 10. Opening +Z removes the top and keeps the bottom. Keep it on its own branch stacked on `kernel/dag-draft-id`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
