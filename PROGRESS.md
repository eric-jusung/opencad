# Progress

## Last change

Branch `kernel/sketch-offset`. PR: https://github.com/eric-jusung/opencad/pull/15 (base `kernel/sketch-pattern`).

`cad_sketch_offset_wire` moves a wire to the left of its direction. The line from (0, 0) to (10, 0), offset by 2, lands on y = 2. A closed 10 mm square offset by 2 pulls the first corner inside the square. The stub left the output segment count at 0.

Test: `kernel-zig/tests/test_sketch_offset.zig` (2 passed).

## Next action

`cad_sketch_trim_curve` still ignores the click and leaves the curves unchanged. Trim the line or arc nearest the click, with a test that the stub's untouched curve fails. Keep it on its own branch stacked on `kernel/sketch-offset`. Do not merge `main`.
