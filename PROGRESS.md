# Progress

## Last change

Branch `kernel/sketch-region-square-lens`. PR: https://github.com/eric-jusung/opencad/pull/116 (base `kernel/sketch-region-two-chains`).

`cad_sketch_extract_regions` keeps a rounded square and a lens that share no point. The 2 by 2 square with a quarter arc from `(1, 0)` to `(2, 1)`, plus two radius-1 arcs centered at `(10, 0)` and `(11, 0)`, reports faces of area 3 + pi/4 and 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps a rounded square and drops a separate Reuleaux triangle that shares no point with it. The 2 by 2 square with a quarter arc from `(1, 0)` to `(2, 1)`, plus the three radius-1 arcs on `(10, 0)`, `(11, 0)`, and `(10.5, sqrt(3)/2)`, should report the square face of area 3 + pi/4 and the Reuleaux face of area 0.5 * (pi - sqrt(3)). Keep it on its own branch stacked on `kernel/sketch-region-square-lens`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
