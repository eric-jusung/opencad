# Progress

## Last change

Branch `kernel/sketch-trim`. PR: https://github.com/eric-jusung/opencad/pull/16 (base `kernel/sketch-offset`).

`cad_sketch_trim_curve` removes the line or arc with `curve_id`. Two lines become one, and the surviving line keeps id 2. An unknown id or a non-finite click returns invalid arguments. The stub left both counts unchanged. The line type has point ids and no coordinates, so this entry cannot clip a segment to the click.

Test: `kernel-zig/tests/test_sketch_trim.zig` (2 passed).

## Next action

`cad_sketch_boolean_2d` still returns without writing the output wire. Combine the two wires with the requested boolean, with a test that the empty output fails. Keep it on its own branch stacked on `kernel/sketch-trim`. Do not merge `main`.
