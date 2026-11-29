# Progress

## Last change

Branch `kernel/sketch-region-three-lenses`. PR: https://github.com/eric-jusung/opencad/pull/121 (base `kernel/sketch-region-lens-round`).

`cad_sketch_extract_regions` keeps three lenses that share no point. The arcs centered at `(0, 0)` and `(1, 0)`, plus the same arcs shifted by 10 in x and by 20 in x, report three faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps two Reuleaux triangles and drops a third triangle that shares no point with them. The arcs on `(0, 0)`, `(1, 0)`, and `(0.5, sqrt(3)/2)`, plus the same arcs shifted by 10 in x and by 20 in x, should report three faces of area 0.5 * (pi - sqrt(3)). Keep it on its own branch stacked on `kernel/sketch-region-three-lenses`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
