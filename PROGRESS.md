# Progress

## Last change

Branch `kernel/sketch-region-lens-round`. PR: https://github.com/eric-jusung/opencad/pull/120 (base `kernel/sketch-region-two-lenses`).

`cad_sketch_extract_regions` keeps a lens and a Reuleaux triangle that share no point. The arcs centered at `(0, 0)` and `(1, 0)` from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, plus the three radius-1 arcs on `(10, 0)`, `(11, 0)`, and `(10.5, sqrt(3)/2)`, report faces of area 2*pi/3 - sqrt(3)/2 and 0.5 * (pi - sqrt(3)).

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps two lenses and drops a third lens that shares no point with them. The arcs centered at `(0, 0)` and `(1, 0)`, plus the same arcs shifted by 10 in x and by 20 in x, should report three faces of area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-lens-round`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
