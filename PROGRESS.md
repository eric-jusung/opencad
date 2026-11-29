# Progress

## Last change

Branch `kernel/cdml-dxf`. PR: https://github.com/eric-jusung/opencad/pull/8 (base `kernel/cdml-while`).

`<dxf target plane-point plane-normal>` sections the named solid and writes a DXF. The 10 mm box cut on z = 5 has a VISIBLE line through `-10.0000`. The same box missed at z = 100 has a header and no LINE entities. A fixed 50×30 projection would not match both files.

Test: `kernel-zig/tests/test_cdml_dxf.zig` (3 passed). The SVG tests still pass after the shared section path.

## Next action

`cad_hlr_project_view` still ignores the solid and projects a fixed 50×30×20 box. Project that solid on the requested view plane, with a test the fixed box fails. Keep it on its own branch stacked on `kernel/cdml-dxf`. Do not merge `main`.
