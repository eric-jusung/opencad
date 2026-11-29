# Progress

## Last change

Branch `kernel/sketch-region-construction`. PR: https://github.com/eric-jusung/opencad/pull/75 (base `kernel/sketch-region-circle-fit`).

`cad_sketch_extract_regions` ignores a construction circle. A full-circle arc of radius 1 with `is_construction` 1 reports no region. A non-construction circle of radius 1 is still one outer region of area pi.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` still measures construction lines. A 4 by 6 rectangle whose four lines have `is_construction` 1 reports area 24. It should report no region. A rectangle with `is_construction` 0 still reports area 24. Keep it on its own branch stacked on `kernel/sketch-region-construction`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
