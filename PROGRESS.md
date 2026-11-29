# Progress

## Last change

Branch `kernel/sketch3d-dof`. PR: https://github.com/eric-jusung/opencad/pull/22 (base `kernel/op-loft`).

`cad_sketch3d_get_dof` counts equations from the constraint type. One point with `AlongX` has 1 degree of freedom, because y and z are removed. A `Distance` or `OnPlane` constraint leaves 2. The old count treated every constraint as one equation, so `AlongX` left 2.

Test: `kernel-zig/tests/test_sketch3d_dof.zig` (2 passed). `tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_dag_evaluate` still builds a 2×2×distance box along Z for an extrude and ignores the direction. An extrude of distance 10 along +X should be 10 mm along X and 2 mm along Z. Keep it on its own branch stacked on `kernel/sketch3d-dof`. Do not merge `main`.
