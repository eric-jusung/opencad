# Progress

## Last change

Branch `kernel/sketch-region-square-round`. PR: https://github.com/eric-jusung/opencad/pull/117 (base `kernel/sketch-region-square-lens`).

`cad_sketch_extract_regions` keeps a rounded square and a Reuleaux triangle that share no point. The 2 by 2 square with a quarter arc from `(1, 0)` to `(2, 1)`, plus the three radius-1 arcs on `(10, 0)`, `(11, 0)`, and `(10.5, sqrt(3)/2)`, reports faces of area 3 + pi/4 and 0.5 * (pi - sqrt(3)).

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps one Reuleaux triangle and drops a second triangle that shares no point with it. The arcs on `(0, 0)`, `(1, 0)`, and `(0.5, sqrt(3)/2)`, plus the same arcs shifted by 10 in x, should report two faces of area 0.5 * (pi - sqrt(3)). Keep it on its own branch stacked on `kernel/sketch-region-square-round`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
