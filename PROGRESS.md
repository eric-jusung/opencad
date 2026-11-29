# Progress

## Last change

Branch `kernel/sketch-region-two-rounds`. PR: https://github.com/eric-jusung/opencad/pull/118 (base `kernel/sketch-region-square-round`).

`cad_sketch_extract_regions` keeps two Reuleaux triangles that share no point. The arcs on `(0, 0)`, `(1, 0)`, and `(0.5, sqrt(3)/2)`, plus the same arcs shifted by 10 in x, report two faces of area 0.5 * (pi - sqrt(3)).

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps one lens and drops a second lens that shares no point with it. The arcs centered at `(0, 0)` and `(1, 0)` from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, plus the same arcs shifted by 10 in x, should report two faces of area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-two-rounds`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
