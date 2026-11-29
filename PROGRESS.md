# Progress

## Last change

Branch `kernel/sketch-region-two-crossings`. PR: https://github.com/eric-jusung/opencad/pull/96 (base `kernel/sketch-region-cross-chord`).

`cad_sketch_extract_regions` keeps every chord that crosses one diameter. A diameter on `y = 0` plus chords on `x = 0.5` and `x = -0.5` reports four faces of area pi/6 - sqrt(3)/8 and two faces of area pi/6 + sqrt(3)/4.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps the first chord when two chords cross each other. Chords on `x = 0.5` and `y = 0.5` report two faces. They should report four: area pi/12 + 1/4 - sqrt(3)/4, two of area pi/4 - 1/4, and area 5*pi/12 + 1/4 + sqrt(3)/4. Keep it on its own branch stacked on `kernel/sketch-region-two-crossings`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
