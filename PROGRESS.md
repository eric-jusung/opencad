# Progress

## Last change

Branch `kernel/sketch-region-stacked-chords`. PR: https://github.com/eric-jusung/opencad/pull/94 (base `kernel/sketch-region-both-chords`).

`cad_sketch_extract_regions` cuts a semicircle that holds more than one chord. A diameter on `y = 0` plus chords on `y = 0.5` and `y = sqrt(3)/2` reports faces of area pi/2, pi/6 + sqrt(3)/4, pi/6, and pi/6 - sqrt(3)/4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chord that crosses a diameter. A diameter on `y = 0` and a chord on `x = 0.5` report two faces of area pi/2. The crossing should report two faces of area pi/6 - sqrt(3)/8 and two faces of area pi/3 + sqrt(3)/8. Keep it on its own branch stacked on `kernel/sketch-region-stacked-chords`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
