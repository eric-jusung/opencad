# Progress

## Last change

Branch `kernel/sketch-region-cross-chord`. PR: https://github.com/eric-jusung/opencad/pull/95 (base `kernel/sketch-region-stacked-chords`).

`cad_sketch_extract_regions` keeps a chord that crosses a diameter. A diameter on `y = 0` and a chord on `x = 0.5` report two faces of area pi/6 - sqrt(3)/8 and two faces of area pi/3 + sqrt(3)/8.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only one chord that crosses a diameter. A diameter on `y = 0` plus chords on `x = 0.5` and `x = -0.5` reports two faces of area pi/2. The three lines should report four faces of area pi/6 - sqrt(3)/8 and two faces of area pi/6 + sqrt(3)/4. Keep it on its own branch stacked on `kernel/sketch-region-cross-chord`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
