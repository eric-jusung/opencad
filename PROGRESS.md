# Progress

## Last change

Branch `kernel/op-revolve-wire`. PR: https://github.com/eric-jusung/opencad/pull/19 (base `kernel/op-extrude-wire`).

`cad_op_revolve_wire` revolves a closed line loop around the axis. Profile x is the radius and profile y runs along the axis. A rectangle from radius 2 to 4 and height 6, spun a full turn about an axis through z = 10, has volume between 200 and 250 mm³ and stands from z = 10 to z = 16. The same profile about +X is 6 mm along x and 8 mm across. The old path was a radius-1.5, height-3 cylinder and ignored the axis.

Test: `kernel-zig/tests/test_op_revolve_wire.zig` (2 passed).

## Next action

`cad_op_sweep_wire` still returns a 1×1×5 box and ignores the profile and the path. Sweep the profile along the path, with a test that the fixed box fails. Keep it on its own branch stacked on `kernel/op-revolve-wire`. Do not merge `main`.
