# Progress

## Last change

Branch `kernel/op-hole`. PR: https://github.com/eric-jusung/opencad/pull/12 (base `kernel/hlr-detail`).

`cad_op_hole_wizard` subtracts a cylinder of the given diameter and depth. A 10 mm box is 1000 mm³. A diameter-4, depth-5 hole drops that volume, and the pass-through stub left it at 1000. A counterbore and a 90° countersink each remove more than the plain hole.

Test: `kernel-zig/tests/test_op_hole.zig` (2 passed).

## Next action

`cad_op_split_body` still writes the same handle to both outputs and ignores the plane. Split the solid into the two half-spaces, with a test that the two results are not the same solid. Keep it on its own branch stacked on `kernel/op-hole`. Do not merge `main`.
