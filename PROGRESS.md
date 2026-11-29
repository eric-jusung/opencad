# Progress

## Last change

Branch `kernel/dag-datum-angle`. PR: https://github.com/eric-jusung/opencad/pull/43 (base `kernel/dag-sketch-origin`).

`cad_dag_evaluate` rotates an Angle datum's normal by `angle_rad` toward world +X. A +Z normal and angle π/2 becomes +X. A 0.1 rad draft with pull +X moves the y = -2 face out by about 0.2 mm at both ends. The old path kept +Z, so only the top moved, by about 1 mm.

Test: `kernel-zig/tests/test_dag_datum_angle.zig` (2 passed).

## Next action

A datum plane of type Midplane ignores the parent solid and stays on the given origin. Put the plane through the parent's bbox center along the normal. The 40 mm³ bar runs z = 0..10, so a +Z midplane sits at z = 5. A 0.1 rad draft with pull +Z then pulls the bottom in to about x = 1.5 and the top out to about x = 2.5. An origin at z = 0 leaves the bottom at x = 2 and pushes the top to about x = 3. Keep it on its own branch stacked on `kernel/dag-datum-angle`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
