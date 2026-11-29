# Progress

## Last change

Branch `kernel/sketch-region-four-lenses`. PR: https://github.com/eric-jusung/opencad/pull/128 (base `kernel/sketch-region-eight-three-lenses`).

`cad_sketch_extract_regions` keeps four lenses that share no point. The arcs centered at `(0, 0)` and `(1, 0)`, plus the same arcs shifted by 10, by 20, and by 30 in x, report four faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops two lenses that share one endpoint. The arcs centered at `(0, 0)` and `(1, 0)`, from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, plus the arcs centered at `(0, sqrt(3))` and `(1, sqrt(3))`, from `(0.5, sqrt(3)/2)` to `(0.5, 3*sqrt(3)/2)`, should report two faces of area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-four-lenses`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
