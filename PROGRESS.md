# Progress

## Last change

Branch `kernel/dag-sketch-origin`. PR: https://github.com/eric-jusung/opencad/pull/42 (base `kernel/dag-extrude-sketch-add`).

`cad_dag_evaluate` starts a sketch square at the direction field. Direction `(0, 4, 0)` and side 2, extruded along +Z, start at x = 4 and stay 2 mm wide. The old path started at x = 0. A revolve uses the same shifted square.

Test: `kernel-zig/tests/test_dag_sketch.zig` (4 passed).

## Next action

A datum plane of type Angle ignores `angle_rad`. Rotate the normal by that angle toward world +X. A +Z normal and angle π/2 becomes +X. A 0.1 rad draft that uses it, with pull +X, moves the x = 2 side of the bar past x = 2.05 at both the bottom and the top, and the top stays under x = 2.5. The old +Z datum leaves the bottom at x = 2 and pushes the top to about x = 3. Keep it on its own branch stacked on `kernel/dag-sketch-origin`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
