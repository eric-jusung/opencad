# Progress

## Last change

Branch `kernel/op-loft`. PR: https://github.com/eric-jusung/opencad/pull/21 (base `kernel/op-sweep-wire`).

`cad_op_loft_wires` joins closed line sections with a ruled surface. Section i lies at z = i. Two 10 mm squares have volume 100 mm³ and are 1 mm tall. A 10 mm square lofted to a 2 mm square has volume about 41 mm³. The old path was a 2×2×3 box.

Test: `kernel-zig/tests/test_op_loft.zig` (2 passed).

## Next action

`cad_sketch3d_get_dof` still counts every constraint as one equation. An `AlongX` constraint on one point should leave 1 degree of freedom, and the current count leaves 2. Count equations from the constraint type, with a test that the single-equation result fails. Keep it on its own branch stacked on `kernel/op-loft`. Do not merge `main`.
