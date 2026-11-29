# Progress

## Last change

Branch `kernel/dag-fillet-edge`. PR: https://github.com/eric-jusung/opencad/pull/49 (base `kernel/dag-draft-face`).

`cad_dag_evaluate` fillets only the vertical edge at the minimum corner when `target_topo_count` is greater than zero. A 0.4 mm fillet moves `(0, -2, 0)` and leaves `(2, 0, 0)`. Filleting every edge moves that opposite corner too.

Test: `kernel-zig/tests/test_dag_fillet.zig` (3 passed).

## Next action

`cad_dag_evaluate` still chamfers every convex edge and ignores `target_topo_count`. When the count is greater than zero, chamfer only the vertical edge at `(0, -2)`. A 0.4 mm chamfer then leaves `(2, 0, 0)` in place and puts a vertex on the bevel midpoint `(0.2, -1.8, 5)`. Chamfering every edge moves `(2, 0, 0)` as well. Keep it on its own branch stacked on `kernel/dag-fillet-edge`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
