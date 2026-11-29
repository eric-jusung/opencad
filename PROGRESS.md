# Progress

## Last change

Branch `kernel/sketch-region-two-chords`. PR: https://github.com/eric-jusung/opencad/pull/91 (base `kernel/sketch-region-offset-secant`).

`cad_sketch_extract_regions` splits a circle on every non-crossing off-center secant. Lines from `(-2, 0.5)` to `(2, 0.5)` and from `(-2, -0.5)` to `(2, -0.5)` report two faces of area pi/3 - sqrt(3)/4 and one face of area pi/3 + sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` ignores a chord once a diameter is present. A line from `(-2, 0)` to `(2, 0)` plus a line from `(-2, 0.5)` to `(2, 0.5)` reports two faces of area pi/2. The chord should leave three faces: area pi/2, area pi/6 + sqrt(3)/4, and area pi/3 - sqrt(3)/4. Keep it on its own branch stacked on `kernel/sketch-region-two-chords`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
