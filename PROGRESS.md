# Progress

## Last change

Branch `kernel/sketch-region-two-lenses`. PR: https://github.com/eric-jusung/opencad/pull/119 (base `kernel/sketch-region-two-rounds`).

`cad_sketch_extract_regions` keeps two lenses that share no point. The arcs centered at `(0, 0)` and `(1, 0)` from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, plus the same arcs shifted by 10 in x, report two faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps a lens and drops a Reuleaux triangle that shares no point with it. The arcs centered at `(0, 0)` and `(1, 0)` from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, plus the three radius-1 arcs on `(10, 0)`, `(11, 0)`, and `(10.5, sqrt(3)/2)`, should report the lens face of area 2*pi/3 - sqrt(3)/2 and the triangle face of area 0.5 * (pi - sqrt(3)). Keep it on its own branch stacked on `kernel/sketch-region-two-lenses`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
