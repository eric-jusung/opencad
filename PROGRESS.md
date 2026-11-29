# Progress

## Last change

Branch `kernel/sketch-region-cross-chords`. PR: https://github.com/eric-jusung/opencad/pull/97 (base `kernel/sketch-region-two-crossings`).

`cad_sketch_extract_regions` keeps both chords when they cross each other. Chords on `x = 0.5` and `y = 0.5` report four faces: area pi/12 + 1/4 - sqrt(3)/4, two of area pi/4 - 1/4, and area 5*pi/12 + 1/4 + sqrt(3)/4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chord that crosses a diameter when another chord sits beside that diameter. A diameter on `y = 0`, a chord on `y = 0.5`, and a chord on `x = 0.5` report three faces. They should report six: pi/6 - sqrt(3)/8, pi/3 + sqrt(3)/8, pi/12 + 1/4 - sqrt(3)/4, pi/4 - 1/4, pi/12 - 1/4 + sqrt(3)/8, and pi/12 + 1/4 + sqrt(3)/8. Keep it on its own branch stacked on `kernel/sketch-region-cross-chords`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
