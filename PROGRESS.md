# Progress

## Last change

Branch `kernel/sketch-region-sixty-five-chain`. PR: https://github.com/eric-jusung/opencad/pull/192 (base `kernel/sketch-region-sixty-four-chain`).

`cad_sketch_extract_regions` keeps a chain of sixty-five lenses. The chain of sixty-four, plus the arcs centered at `(0, 64*sqrt(3))` and `(1, 64*sqrt(3))`, from `(0.5, 127*sqrt(3)/2)` to `(0.5, 129*sqrt(3)/2)`, reports sixty-five faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of sixty-six lenses. Add the arcs centered at `(0, 65*sqrt(3))` and `(1, 65*sqrt(3))`, from `(0.5, 129*sqrt(3)/2)` to `(0.5, 131*sqrt(3)/2)`, to the chain of sixty-five. All sixty-six faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-sixty-five-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
