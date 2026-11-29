# Progress

## Last change

Branch `kernel/sketch-region-corner-meet`. PR: https://github.com/eric-jusung/opencad/pull/80 (base `kernel/sketch-region-chain-meet`).

`cad_sketch_extract_regions` joins the next line when its end occupies the current tip's place. A 4 by 6 rectangle whose bottom ends at point id 2 at `(4, 0)`, while the right side starts at point id 6 at `(4, 0)`, reports area 24.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` follows the first line that leaves a corner. A spur from `(4, 0)` to `(5, 0)` listed before the right side of a 4 by 6 rectangle takes that corner, so the rectangle reports no region. The closed rectangle should still report area 24. Keep it on its own branch stacked on `kernel/sketch-region-corner-meet`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
