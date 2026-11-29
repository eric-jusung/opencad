# Progress

## Last change

Branch `kernel/sketch-region-points`. PR: https://github.com/eric-jusung/opencad/pull/66 (base `kernel/sketch-chamfer-line`).

`cad_sketch_extract_regions` measures the bound point table. A 4 by 6 rectangle reports area 24. With no table bound, a four-line loop still reports area 100.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` walks vertices in line-array order, not along shared endpoints. A 4 by 6 rectangle listed as bottom `(0, 0)-(4, 0)`, top `(4, 6)-(0, 6)`, right `(4, 0)-(4, 6)`, left `(0, 6)-(0, 0)` reports area 0. Chaining each line to the one that starts where it ends should still report area 24. Keep it on its own branch stacked on `kernel/sketch-region-points`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
