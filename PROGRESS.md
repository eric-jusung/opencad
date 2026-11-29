# Progress

## Last change

Branch `kernel/dag-shell-rim`. PR: https://github.com/eric-jusung/opencad/pull/47 (base `kernel/dag-shell-open`).

`cad_dag_evaluate` joins the outer loop of an open shell to the offset loop. An inward 0.3 mm opening of the bar has a rim triangle with one vertex at z = 10 and another at z = 9.7. The top cap stays absent. Removing the caps alone left no such triangle.

Test: `kernel-zig/tests/test_dag_shell.zig` (4 passed).

## Next action

`cad_dag_evaluate` still drafts every side face and ignores `draft_face_count`. When the count is greater than zero, tilt only the face whose outward normal is closest to +Y. A 0.1 rad draft, neutral at z = 0 and pull +Z, then moves the top of that face past y = 0.5 and leaves the top's x at 2. Drafting every face pushes the top to about x = 3. Keep it on its own branch stacked on `kernel/dag-shell-rim`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
