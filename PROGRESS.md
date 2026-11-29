# Progress

## Last change

Branch `kernel/sketch-region-closed`. PR: https://github.com/eric-jusung/opencad/pull/77 (base `kernel/sketch-region-guide-lines`).

`cad_sketch_extract_regions` keeps a line chain only when it returns to its start. A 4 by 6 rectangle whose closing line `(0, 6)-(0, 0)` is construction reports no region. A fully closed rectangle still reports area 24.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` treats a full circle as closed only when the start and end ids match. An arc of radius 1 from point id 1 at `(0, 0)` to point id 2 at `(0, 0)`, with center id 1, reports no region. The ends are the same place, so it should report one outer region of area pi. Keep it on its own branch stacked on `kernel/sketch-region-closed`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
