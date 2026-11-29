# Progress

## Last change

Branch `kernel/cdml-svg`. PR: https://github.com/eric-jusung/opencad/pull/6 (base `kernel/op-thread`).

`<svg target plane-point plane-normal>` sections the named solid and writes an SVG drawing. The 10 mm box cut on z = 5 produces a visible curve through `-10.000`. The same box missed at z = 100 produces a sheet with no visible curves. A fixed 50×30 projection would not match both results.

Test: `kernel-zig/tests/test_cdml_svg.zig` (3 passed).

## Next action

CDML `<while>` should repeat its children while the predicate is non-negative, and stop at an explicit iteration cap. Keep it on its own branch stacked on `kernel/cdml-svg`. Do not merge `main`.
