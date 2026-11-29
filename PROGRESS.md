# Progress

## Last change

Branch `kernel/dag-chamfer-id`. PR: https://github.com/eric-jusung/opencad/pull/51 (base `kernel/dag-chamfer-edge`).

`cad_dag_evaluate` chamfers the vertical edge at `(2, 0)` when the first `target_topo_ids` entry is non-zero. A 0.4 mm chamfer leaves `(0, -2, 0)` and puts a vertex on `(1.8, -0.2, 5)`. A zero id still chamfers the minimum corner.

Test: `kernel-zig/tests/test_dag_chamfer.zig` (4 passed).

## Next action

`cad_dag_evaluate` still fillets the minimum corner and ignores `target_topo_ids`. When the first id is non-zero, fillet the vertical edge at `(2, 0)` instead. A 0.4 mm fillet then leaves `(0, -2, 0)` and moves `(2, 0, 0)`. Always filleting the minimum corner moves `(0, -2, 0)` and leaves `(2, 0, 0)`. Keep it on its own branch stacked on `kernel/dag-chamfer-id`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
