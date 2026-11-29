# Progress

## Last change

Branch `kernel/op-thread`. PR: https://github.com/eric-jusung/opencad/pull/5 (base `kernel/hlr-section`).

`cad_op_thread` subtracts a helical prism from the solid when `is_modeled` is set. A 10 mm box is 1000 mm³. After a diameter-4, pitch-2 groove the volume is about 944 mm³. The previous function returned the same solid, and that volume check failed before this cut existed.

Test: `kernel-zig/tests/test_op_thread.zig` (1 passed).

## Next action

Wire one CDML document through the SVG or DXF exporter under `kernel-zig/src/cam_hlr` and check the file. Keep that on its own branch stacked on `kernel/op-thread`. Do not merge `main`.
