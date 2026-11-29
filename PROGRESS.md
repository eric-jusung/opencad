# Progress

## Last change

Branch `kernel/sketch-region-secant`. PR: https://github.com/eric-jusung/opencad/pull/89 (base `kernel/sketch-region-chord`).

`cad_sketch_extract_regions` splits a circle where a line crosses it, even when the endpoints lie outside. A line from `(-2, 0)` to `(2, 0)` across a radius-1 circle reports two faces of area pi/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` ignores an off-center secant whose ends lie outside the circle. A line from `(-2, 0.5)` to `(2, 0.5)` across a radius-1 circle leaves one region of area pi. The chord should split it into a face of area pi/3 - sqrt(3)/4 and a face of area 2*pi/3 + sqrt(3)/4. Keep it on its own branch stacked on `kernel/sketch-region-secant`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
