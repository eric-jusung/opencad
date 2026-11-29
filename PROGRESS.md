# Progress

## Last change

Branch `kernel/op-split`. PR: https://github.com/eric-jusung/opencad/pull/13 (base `kernel/op-hole`).

`cad_op_split_body` clips the mesh on the plane and caps the cut. The normal points into the positive half. A 10 mm box cut at z = 5 becomes two solids of 500 mm³, and their volumes add back to 1000. A plane at z = 100 leaves the positive side empty and the negative side at 1000 mm³. The old function wrote the same handle to both outputs.

Test: `kernel-zig/tests/test_op_split.zig` (2 passed).

## Next action

`cad_sketch_pattern_2d` still returns zero wires. Repeat the base wire by the given rectangular or circular pattern, with a test that the stub's empty result fails. Keep it on its own branch stacked on `kernel/op-split`. Do not merge `main`.
