# Progress

## Last change

Branch `kernel/sketch-region-joined-lenses`. PR: https://github.com/eric-jusung/opencad/pull/129 (base `kernel/sketch-region-four-lenses`).

`cad_sketch_extract_regions` keeps two lenses that share one endpoint. The arcs centered at `(0, 0)` and `(1, 0)`, from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, plus the arcs centered at `(0, sqrt(3))` and `(1, sqrt(3))`, from `(0.5, sqrt(3)/2)` to `(0.5, 3*sqrt(3)/2)`, report two faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of three lenses. The arcs centered at `(0, 0)` and `(1, 0)`, from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, the arcs centered at `(0, sqrt(3))` and `(1, sqrt(3))`, from `(0.5, sqrt(3)/2)` to `(0.5, 3*sqrt(3)/2)`, and the arcs centered at `(0, 2*sqrt(3))` and `(1, 2*sqrt(3))`, from `(0.5, 3*sqrt(3)/2)` to `(0.5, 5*sqrt(3)/2)`, should report three faces of area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-joined-lenses`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
