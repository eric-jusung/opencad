# Progress

## Last change

Branch `kernel/op-loft-continuity`. PR: https://github.com/eric-jusung/opencad/pull/57 (base `kernel/sketch-boolean-union`).

`cad_op_loft_wires` inserts a ring at z = 0.5 when continuity is greater than zero. Two identical 2 mm squares then have a vertex there whose x exceeds 2.2. Continuity 0 stays ruled, so no vertex has z between 0.2 and 0.8.

Test: `kernel-zig/tests/test_op_loft.zig` (3 passed).

## Next action

`cad_op_loft_wires` uses the same 1.5 scale for every continuity above zero. Continuity 2 of two identical 2 mm squares should scale the mid ring by 2, so its x exceeds 2.8. Continuity 1 stays under 2.6. Keep it on its own branch stacked on `kernel/op-loft-continuity`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
