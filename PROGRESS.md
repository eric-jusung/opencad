# Progress

## Last change

Branch `kernel/sketch-region-round-tri`. PR: https://github.com/eric-jusung/opencad/pull/105 (base `kernel/sketch-region-split-chord`).

`cad_sketch_extract_regions` keeps three arcs that meet only each other. Arcs of radius 1 on `(0, 0)`, `(1, 0)`, and `(0.5, sqrt(3)/2)`, each centered at one point and ending at the other two, report one face of area 0.5 * (pi - sqrt(3)).

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` skips two arcs that meet only each other. Arcs of radius 1 centered at `(0, 0)` and `(1, 0)`, both running from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, report no region. They should report one face of area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-round-tri`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
