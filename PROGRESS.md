# Progress

## Last change

Branch `kernel/dag-shell-bottom`. PR: https://github.com/eric-jusung/opencad/pull/54 (base `kernel/dag-draft-id`).

`cad_dag_evaluate` opens the shell face closest to -Z when the first `open_face_ids` entry is non-zero. An inward 0.3 mm shell has no triangle with all three vertices below z = 0.1, and still has a triangle on z = 10. A zero id still opens the top.

Test: `kernel-zig/tests/test_dag_shell.zig` (5 passed).

## Next action

`cad_sketch_boolean_2d` subtract of a cutter that lies entirely inside the subject keeps the subject, because the loops do not cross. A 10 mm square minus a 2 mm square at its center should include the cutter corner `(4, 4)` in the result and still include `(0, 0)`. The current result has only the subject's corners. Keep it on its own branch stacked on `kernel/dag-shell-bottom`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
