# Progress

## Last change

Branch `kernel/hlr-detail`. PR: https://github.com/eric-jusung/opencad/pull/11 (base `kernel/hlr-auxiliary`).

`cad_hlr_detail_view` keeps projected curves that meet the circle and scales them about its center. The front outline of a 10 mm square at x = 40 is 5 mm from (45, 5). Radius 6 and scale 2 stretch that square to about 20 mm and move the left edge to x = 35. Radius 3 misses the outline, so the detail is empty. Ignoring the circle cannot match both.

Test: `kernel-zig/tests/test_hlr_detail.zig` (2 passed).

## Next action

`cad_op_hole_wizard` still returns the input solid. A volume test has to fail on that stub and pass only after a hole removes material. Keep it on its own branch stacked on `kernel/hlr-detail`. Do not merge `main`.
