# Progress

## Last change

Branch `kernel/sketch-region-reverse`. PR: https://github.com/eric-jusung/opencad/pull/68 (base `kernel/sketch-region-chain`).

`cad_sketch_extract_regions` follows an edge stored backward. A 4 by 6 rectangle whose left edge runs from `(0, 0)` to `(0, 6)` reports area 24.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` keeps only the first chain. A 4 by 6 rectangle followed by a separate 2 by 2 square reports one region of area 24. The square should be a second region of area 4. Keep it on its own branch stacked on `kernel/sketch-region-reverse`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
