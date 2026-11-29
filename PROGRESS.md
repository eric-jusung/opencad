# Progress

## Last change

Branch `kernel/op-loft-g2`. PR: https://github.com/eric-jusung/opencad/pull/58 (base `kernel/op-loft-continuity`).

`cad_op_loft_wires` scales the mid ring by 2 when continuity is 2. Two identical 2 mm squares then have a mid-ring x greater than 2.8. Continuity 1 stays under 2.6.

Test: `kernel-zig/tests/test_op_loft.zig` (4 passed).

## Next action

`solid_revolve_profile` leaves a partial turn open. A half turn about +Z of the profile `(5, -2), (8, -2), (8, 2), (5, 2)` has no triangle whose three vertices all sit at x = 0. Capping both ends adds that triangle. A full turn stays a closed tube and does not add those caps. Keep it on its own branch stacked on `kernel/op-loft-g2`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
