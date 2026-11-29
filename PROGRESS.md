# Progress

## Last change

Branch `kernel/op-extrude-wire`. PR: https://github.com/eric-jusung/opencad/pull/18 (base `kernel/sketch-boolean`).

`cad_op_extrude_wire` extrudes a closed line loop along `dir`. A 10 mm square extruded 4 mm along +Z has volume 400 mm³ and is 10 mm wide. The same square along +X is 4 mm thick in x and 10 mm in y and z. The old path was a 2×2×depth box and ignored the direction.

Test: `kernel-zig/tests/test_op_extrude_wire.zig` (2 passed).

## Next action

`cad_op_revolve_wire` still ignores the axis and returns a cylinder of radius 1.5 and height 3. Revolve the wire around the supplied axis, with a test that the fixed cylinder fails. Keep it on its own branch stacked on `kernel/op-extrude-wire`. Do not merge `main`.
