# Progress

## Last change

Branch `kernel/cdml-while`. PR: https://github.com/eric-jusung/opencad/pull/7 (base `kernel/cdml-svg`).

`<while var expr max>` binds the index, runs the body while the expression is non-negative, and stops at `max`. `expr="1.5 - ref(i)"` with `max="8"` builds the box at `i = 0` and `i = 1`, then stops, so the surviving solid sits at x = 40. A document variable `i = 7` is restored. `expr="-1"` does not enter the body. A missing `max` returns `0x0104`. `max="80"` returns `0x0202`.

Test: `kernel-zig/tests/test_cdml_while.zig` (3 passed).

## Next action

Add `<dxf>` beside `<svg>` so the same section plane writes a DXF. Keep it on its own branch stacked on `kernel/cdml-while`. Do not merge `main`.
