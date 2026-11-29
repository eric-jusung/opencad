# Progress

## Last change

Branch `kernel/op-revolve-caps`. PR: https://github.com/eric-jusung/opencad/pull/59 (base `kernel/op-loft-g2`).

`solid_revolve_profile` caps both ends of a partial turn. A half turn about +Z of the annulus profile has a triangle whose three vertices sit at x = 0. A full turn has no such triangle.

Test: `kernel-zig/tests/test_op_revolve_wire.zig` (3 passed). `test_dag_revolve.zig` (2 passed).

## Next action

`cad_sketch_trim_curve` deletes the whole line and ignores the click. A line from `(0, 0)` to `(10, 0)` clicked at `(6, 0)` should keep one line ending at `(6, 0)`. Deleting it leaves the line count at 0. Keep it on its own branch stacked on `kernel/op-revolve-caps`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
