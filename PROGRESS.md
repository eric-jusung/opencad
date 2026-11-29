# Progress

## Last change

Branch `kernel/sketch-pattern`. PR: https://github.com/eric-jusung/opencad/pull/14 (base `kernel/op-split`).

`cad_sketch_pattern_2d` copies the wire. A 2 by 2 grid at spacing 20 and 15 produces four wires, and the far copy starts at (20, 15). Four copies around the origin by a full turn put the second copy's start at (0, 10). The stub returned a count of zero.

Test: `kernel-zig/tests/test_sketch_pattern.zig` (2 passed).

## Next action

`cad_sketch_offset_wire` still returns without writing the offset wire. Offset the segment endpoints by the supplied distance, with a test that the untouched output fails. Keep it on its own branch stacked on `kernel/sketch-pattern`. Do not merge `main`.
