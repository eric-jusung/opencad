# Progress

## Last change

Branch `kernel/hlr-auxiliary`, stacked on `kernel/hlr-project`.

`cad_hlr_auxiliary_view` projects the mesh along the supplied direction. A 10×10×4 box at x = 40, viewed along +X, draws the 10 by 4 YZ face near the origin. Viewed along +Z, the drawing is about 10 by 10 and starts past x = 30. Ignoring the direction cannot match both. A zero direction returns invalid arguments.

Test: `kernel-zig/tests/test_hlr_auxiliary.zig` (2 passed).

## Next action

`cad_hlr_detail_view` still ignores center, radius, and scale. Keep the curves inside the circle and scale them, with a test that an ignored circle fails. Keep it on its own branch stacked on `kernel/hlr-auxiliary`. Do not merge `main`.
