# Progress

## Last change

Branch `kernel/dag-shell-open`. PR: https://github.com/eric-jusung/opencad/pull/46 (base `kernel/dag-datum-tangent`).

`cad_dag_evaluate` leaves a face open when `open_face_count` is greater than zero. The omitted face is the one closest to +Z. An inward 0.3 mm shell of the bar has no triangle on z = 10. The side walls still meet at `(0, -2, 10)`. A closed shell keeps the top cap.

Test: `kernel-zig/tests/test_dag_shell.zig` (3 passed).

## Next action

An open shell still has no rim between the outer loop and the inner loop. Connect them. An inward 0.3 mm opening should include a triangle with one vertex at z = 10 and another at z = 9.7. The current opening has the two caps removed and no such triangle. Keep it on its own branch stacked on `kernel/dag-shell-open`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
