# Progress

## Last change

Branch `kernel/sketch-region-mixed-chords`. PR: https://github.com/eric-jusung/opencad/pull/98 (base `kernel/sketch-region-cross-chords`).

`cad_sketch_extract_regions` keeps a chord that crosses a diameter when another chord sits beside that diameter. A diameter on `y = 0`, a chord on `y = 0.5`, and a chord on `x = 0.5` report six faces: pi/6 - sqrt(3)/8, pi/3 + sqrt(3)/8, pi/12 + 1/4 - sqrt(3)/4, pi/4 - 1/4, pi/12 - 1/4 + sqrt(3)/8, and pi/12 + 1/4 + sqrt(3)/8.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chord that crosses a diameter when a chord sits on each side. A diameter on `y = 0`, chords on `y = 0.5` and `y = -0.5`, and a chord on `x = 0.5` report four faces. They should report eight: two of area pi/12 + 1/4 - sqrt(3)/4, two of area pi/4 - 1/4, two of area pi/12 - 1/4 + sqrt(3)/8, and two of area pi/12 + 1/4 + sqrt(3)/8. Keep it on its own branch stacked on `kernel/sketch-region-mixed-chords`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
