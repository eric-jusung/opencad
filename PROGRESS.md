# Progress

## Last change

Branch `kernel/dag-datum-midplane`. PR: https://github.com/eric-jusung/opencad/pull/44 (base `kernel/dag-datum-angle`).

`cad_dag_evaluate` puts a Midplane datum through the parent solid's bounding-box center. The 40 mm³ bar runs z = 0..10, so a +Z midplane sits at z = 5. A 0.1 rad draft with pull +Z pulls the bottom in to about x = 1.5 and the top out to about x = 2.5. The old path left the origin at z = 0, so the bottom stayed at x = 2 and the top went to about x = 3.

Test: `kernel-zig/tests/test_dag_datum_midplane.zig` (2 passed).

## Next action

A datum plane of type Tangent ignores the parent and stays on the given origin. Put the plane on the parent's far face along the normal. The bar runs z = 0..10, so a +Z tangent sits at z = 10. A 0.1 rad draft with pull +Z then leaves the top near x = 2 and pulls the bottom in to about x = 1. An origin at z = 0 leaves the bottom at x = 2 and pushes the top to about x = 3. Keep it on its own branch stacked on `kernel/dag-datum-midplane`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
