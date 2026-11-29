# Progress

## Last change

Branch `kernel/op-sweep-wire`. PR: https://github.com/eric-jusung/opencad/pull/20 (base `kernel/op-revolve-wire`).

`cad_op_sweep_wire` carries a closed profile along a 3D polyline. A 10 mm square swept through (0, 0, 0), (0, 0, 10), and (0, 0, 20) has volume 2000 mm³ and is 20 mm tall. The same square swept 30 mm along X is 30 mm long. The old path was a 1×1×5 box.

Test: `kernel-zig/tests/test_op_sweep_wire.zig` (2 passed).

## Next action

`cad_op_loft_wires` still returns a 2×2×3 box and ignores the section wires. Loft between the supplied sections, with a test that the fixed box fails. Keep it on its own branch stacked on `kernel/op-sweep-wire`. Do not merge `main`.
