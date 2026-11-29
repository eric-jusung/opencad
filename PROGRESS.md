# Progress

## Last change

Branch `kernel/sketch-region-both-chords`. PR: https://github.com/eric-jusung/opencad/pull/93 (base `kernel/sketch-region-diameter-chord`).

`cad_sketch_extract_regions` cuts each side of a diameter when that side holds one chord. A diameter on `y = 0` plus chords on `y = 0.5` and `y = -0.5` reports two faces of area pi/3 - sqrt(3)/4 and two faces of area pi/6 + sqrt(3)/4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps a semicircle whole when two chords lie on the same side of a diameter. A diameter on `y = 0` plus chords on `y = 0.5` and `y = sqrt(3)/2` reports two faces of area pi/2. Those chords should report four faces: area pi/2, area pi/6 + sqrt(3)/4, area pi/6, and area pi/6 - sqrt(3)/4. Keep it on its own branch stacked on `kernel/sketch-region-both-chords`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
