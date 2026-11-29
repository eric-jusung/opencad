# Progress

## Last change

Branch `kernel/sketch-trim-click`. PR: https://github.com/eric-jusung/opencad/pull/60 (base `kernel/op-revolve-caps`).

`cad_sketch_trim_curve` shortens a line to the click when the point table is bound. A line from `(0, 0)` to `(10, 0)` clicked at `(6, 0)` stays one line and its end moves to `(6, 0)`. Without the table the curve is still removed.

Test: `kernel-zig/tests/test_sketch_trim.zig` (3 passed).

## Next action

`cad_sketch_trim_curve` still deletes an arc and ignores the click. An arc of radius 1 about `(0, 0)`, from `(1, 0)` to `(0, 1)`, clicked at `(0.5, sqrt(3)/2)` should keep the arc and move its end to that point. Deleting it leaves the arc count at 0. Keep it on its own branch stacked on `kernel/sketch-trim-click`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
