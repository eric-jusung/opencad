# Progress

## Last change

Branch `kernel/sketch-region-seventy-five-chain`. PR: https://github.com/eric-jusung/opencad/pull/202 (base `kernel/sketch-region-seventy-four-chain`).

`cad_sketch_extract_regions` keeps a chain of seventy-five lenses. The chain of seventy-four, plus the arcs centered at `(0, 74*sqrt(3))` and `(1, 74*sqrt(3))`, from `(0.5, 147*sqrt(3)/2)` to `(0.5, 149*sqrt(3)/2)`, reports seventy-five faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of seventy-six lenses. Add the arcs centered at `(0, 75*sqrt(3))` and `(1, 75*sqrt(3))`, from `(0.5, 149*sqrt(3)/2)` to `(0.5, 151*sqrt(3)/2)`, to the chain of seventy-five. All seventy-six faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-seventy-five-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
