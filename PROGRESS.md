# Progress

## Last change

Branch `kernel/sketch-region-chain-meet`. PR: https://github.com/eric-jusung/opencad/pull/79 (base `kernel/sketch-region-circle-meet`).

`cad_sketch_extract_regions` closes a line chain when the free end occupies the start's place. A 4 by 6 rectangle whose last line ends at point id 5 at `(0, 0)`, while the first line starts at point id 1 at `(0, 0)`, reports area 24.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` joins the next line only when the point ids match. A 4 by 6 rectangle whose bottom ends at point id 2 at `(4, 0)`, while the right side starts at point id 6 at `(4, 0)`, reports no region. The corner is the same place, so it should report area 24. Keep it on its own branch stacked on `kernel/sketch-region-chain-meet`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
