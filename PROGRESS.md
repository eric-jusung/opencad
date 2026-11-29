# Progress

## Last change

Branch `kernel/sketch-region-diameter-chord`. PR: https://github.com/eric-jusung/opencad/pull/92 (base `kernel/sketch-region-two-chords`).

`cad_sketch_extract_regions` keeps a chord that sits beside a diameter. A line from `(-2, 0)` to `(2, 0)` and a line from `(-2, 0.5)` to `(2, 0.5)` report faces of area pi/2, pi/6 + sqrt(3)/4, and pi/3 - sqrt(3)/4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only one chord when a diameter is present. A diameter on `y = 0` plus chords on `y = 0.5` and `y = -0.5` reports two faces of area pi/2. The three lines should report four faces: two of area pi/3 - sqrt(3)/4 and two of area pi/6 + sqrt(3)/4. Keep it on its own branch stacked on `kernel/sketch-region-diameter-chord`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
