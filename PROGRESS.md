# Progress

## Last change

Branch `kernel/sketch-region-offset-secant`. PR: https://github.com/eric-jusung/opencad/pull/90 (base `kernel/sketch-region-secant`).

`cad_sketch_extract_regions` splits a circle on an off-center secant whose ends lie outside. A line from `(-2, 0.5)` to `(2, 0.5)` across a radius-1 circle reports a face of area pi/3 - sqrt(3)/4 and a face of area 2*pi/3 + sqrt(3)/4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only the first off-center secant. A second line from `(-2, -0.5)` to `(2, -0.5)` still leaves two faces. Both chords should report three faces: two of area pi/3 - sqrt(3)/4 and one of area pi/3 + sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-offset-secant`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
