# Progress

## Last change

Branch `kernel/hlr-section`. PR: https://github.com/eric-jusung/opencad/pull/4 (base `kernel/cdml-for`).

`cad_hlr_section_view` intersects the solid mesh with the supplied plane. A 10 mm cube cut on z = 5 has section area 100. The same cube missed by z = 100 has area 0 and no curves. The plane x + y = 10 has area 100√2. The old stub returned the same projection for every plane, so those three results cannot pass together.

Test: `kernel-zig/tests/test_hlr_section.zig` (2 passed) and the slicer test in `kernel-zig/src/cam_hlr/section.zig`.

## Next action

`cad_op_thread` still returns the input solid. A volume test has to fail on that stub and pass only after a helical cut removes material. Keep it on its own branch stacked on `kernel/hlr-section`. Do not merge `main`.
