# Progress

## Last change

Branch `kernel/dag-datum-tangent`. PR: https://github.com/eric-jusung/opencad/pull/45 (base `kernel/dag-datum-midplane`).

`cad_dag_evaluate` puts a Tangent datum on the parent bounding box's far corner along the normal. The 40 mm³ bar runs z = 0..10, so a +Z tangent sits at z = 10. A 0.1 rad draft with pull +Z leaves the top near x = 2 and pulls the bottom in to about x = 1. The old path left the origin at z = 0, so the bottom stayed at x = 2 and the top went to about x = 3.

Test: `kernel-zig/tests/test_dag_datum_tangent.zig` (2 passed).

## Next action

`cad_dag_evaluate` still builds a closed shell and ignores `open_face_count`. When that count is greater than zero, leave the face whose outward normal is closest to +Z open. An inward 0.3 mm shell of the bar then has no vertex at the outer top corner `(0, -2, 10)`. The closed shell keeps that corner. Keep it on its own branch stacked on `kernel/dag-datum-tangent`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
