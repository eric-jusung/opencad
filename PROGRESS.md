# Progress

## Last change

Branch `kernel/sketch-region-circle-meet`. PR: https://github.com/eric-jusung/opencad/pull/78 (base `kernel/sketch-region-closed`).

`cad_sketch_extract_regions` treats an arc as a full circle when its ends occupy the same place. An arc of radius 1 from point id 1 at `(0, 0)` to point id 2 at `(0, 0)` is one outer region of area pi.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` closes a line chain only when the point ids match. A 4 by 6 rectangle whose last line ends at point id 5 at `(0, 0)`, while the first line starts at point id 1 at `(0, 0)`, reports no region. The ends are the same place, so it should report area 24. Keep it on its own branch stacked on `kernel/sketch-region-circle-meet`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
