# Progress

## Last change

Branch `kernel/sketch-boolean`. PR: https://github.com/eric-jusung/opencad/pull/17 (base `kernel/sketch-trim`).

`cad_sketch_boolean_2d` combines two closed wires. The overlap of the squares [0, 10]² and [5, 15]² stays inside [5, 10]². The union spans both squares, out to 15. The difference keeps the (10, 5) notch and drops the part that belongs only to the second square. The stub left the output empty.

Test: `kernel-zig/tests/test_sketch_boolean.zig` (2 passed).

## Next action

`cad_op_extrude_wire` still builds a 2×2×depth box for a wire that is not a circle, and it ignores `dir`. Extrude the wire's actual profile along the direction, with a test that a 10 mm profile is not 2 mm wide. Keep it on its own branch stacked on `kernel/sketch-boolean`. Do not merge `main`.
