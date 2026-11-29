# Progress

## Last change

Branch `kernel/sketch-region-lens-chain`. PR: https://github.com/eric-jusung/opencad/pull/130 (base `kernel/sketch-region-joined-lenses`).

`cad_sketch_extract_regions` keeps a chain of three lenses. The arcs centered at `(0, 0)` and `(1, 0)`, from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, the arcs centered at `(0, sqrt(3))` and `(1, sqrt(3))`, from `(0.5, sqrt(3)/2)` to `(0.5, 3*sqrt(3)/2)`, and the arcs centered at `(0, 2*sqrt(3))` and `(1, 2*sqrt(3))`, from `(0.5, 3*sqrt(3)/2)` to `(0.5, 5*sqrt(3)/2)`, report three faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of four lenses. Add the arcs centered at `(0, 3*sqrt(3))` and `(1, 3*sqrt(3))`, from `(0.5, 5*sqrt(3)/2)` to `(0.5, 7*sqrt(3)/2)`, to the chain of three. All four faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-lens-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
