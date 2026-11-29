# Progress

## Last change

Branch `kernel/sketch-region-chain`. PR: https://github.com/eric-jusung/opencad/pull/67 (base `kernel/sketch-region-points`).

`cad_sketch_extract_regions` chains lines by shared endpoints. A 4 by 6 rectangle listed as bottom `(0, 0)-(4, 0)`, top `(4, 6)-(0, 6)`, right `(4, 0)-(4, 6)`, left `(0, 6)-(0, 0)` reports area 24.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` only follows a line whose start matches the previous end. A 4 by 6 rectangle whose left edge is stored from `(0, 0)` to `(0, 6)` instead of from `(0, 6)` to `(0, 0)` reports area 12. Following that edge backward should still report area 24. Keep it on its own branch stacked on `kernel/sketch-region-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
