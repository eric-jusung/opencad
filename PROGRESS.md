# Progress

## Last change

Branch `kernel/sketch-region-flank-chords`. PR: https://github.com/eric-jusung/opencad/pull/99 (base `kernel/sketch-region-mixed-chords`).

`cad_sketch_extract_regions` keeps a chord that crosses a diameter when a chord sits on each side. A diameter on `y = 0`, chords on `y = 0.5` and `y = -0.5`, and a chord on `x = 0.5` report eight faces: two of area pi/12 + 1/4 - sqrt(3)/4, two of area pi/4 - 1/4, two of area pi/12 - 1/4 + sqrt(3)/8, and two of area pi/12 + 1/4 + sqrt(3)/8.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` skips a partial arc. An arc of radius 1 from `(1, 0)` to `(0, 1)` plus that chord reports no region. It should report one face of area pi/4 - 1/2. Keep it on its own branch stacked on `kernel/sketch-region-flank-chords`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
