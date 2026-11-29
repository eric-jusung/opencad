# Progress

## Last change

Branch `kernel/dag-extrude-dir`. PR: https://github.com/eric-jusung/opencad/pull/23 (base `kernel/sketch3d-dof`).

`cad_dag_evaluate` extrudes a 2 mm square along the feature direction. Distance 10 along +X is 10 mm in x and 2 mm in z. With `symmetric` set, that length is centered on the origin. A zero direction still extrudes along +Z. The old path was a 2×2×distance box along Z.

Test: `kernel-zig/tests/test_dag_extrude.zig` (1 passed).

## Next action

`cad_dag_evaluate` still builds a cylinder of radius 1 and height 2 for a revolve and ignores the axis and the angle. Revolve the default profile around the supplied axis, with a test that the fixed cylinder fails. Keep it on its own branch stacked on `kernel/dag-extrude-dir`. Do not merge `main`.
