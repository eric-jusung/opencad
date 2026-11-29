# Progress

## Last change

Branch `kernel/hlr-project`. PR: https://github.com/eric-jusung/opencad/pull/9 (base `kernel/cdml-dxf`).

`cad_hlr_project_view` projects the mesh silhouette onto the requested view. A 10×10×4 box sitting at x = 40 has a front view about 10 by 10 starting past x = 30, and a top view about 10 by 4. The old path drew a 50×30×20 box at the origin for every solid, so those extents cannot pass together. A missing solid returns invalid arguments.

Test: `kernel-zig/tests/test_hlr_project.zig` (2 passed). `projectBox` is unchanged.

## Next action

`cad_hlr_auxiliary_view` still ignores its direction and calls the plain projection. Use that direction, with a test an ignored direction fails. Keep it on its own branch stacked on `kernel/hlr-project`. Do not merge `main`.
