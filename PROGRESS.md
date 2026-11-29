# Progress

## Last change

Branch `kernel/dag-chamfer-edge`. PR: https://github.com/eric-jusung/opencad/pull/50 (base `kernel/dag-fillet-edge`).

`cad_dag_evaluate` chamfers only the vertical edge at the minimum corner when `target_topo_count` is greater than zero. A 0.4 mm chamfer leaves `(2, 0, 0)` and puts a vertex on the bevel midpoint `(0.2, -1.8, 5)`. Chamfering every edge moves that opposite corner.

Test: `kernel-zig/tests/test_dag_chamfer.zig` (3 passed).

## Next action

`cad_dag_evaluate` still chamfers the minimum corner and ignores `target_topo_ids`. When the first id is non-zero, chamfer the vertical edge at `(2, 0)` instead. A 0.4 mm chamfer then leaves `(0, -2, 0)` and puts a vertex on `(1.8, -0.2, 5)`. Always using the minimum corner puts the vertex on `(0.2, -1.8, 5)`. Keep it on its own branch stacked on `kernel/dag-chamfer-edge`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
