# Progress

## Last change

Branch `kernel/sketch-region-guide-lines`. PR: https://github.com/eric-jusung/opencad/pull/76 (base `kernel/sketch-region-construction`).

`cad_sketch_extract_regions` ignores construction lines. A 4 by 6 rectangle whose four lines have `is_construction` 1 reports no region. A rectangle with `is_construction` 0 still reports area 24.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` still measures an open chain. A 4 by 6 rectangle whose closing line `(0, 6)-(0, 0)` is construction, and the other three lines are not, reports area 12. The profile is not closed, so it should report no region. A fully closed rectangle still reports area 24. Keep it on its own branch stacked on `kernel/sketch-region-guide-lines`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
