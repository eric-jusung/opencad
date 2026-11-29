# Progress

## Last change

Branch `kernel/sketch-region-forty-four-chain`. PR: https://github.com/eric-jusung/opencad/pull/171 (base `kernel/sketch-region-forty-three-chain`).

`cad_sketch_extract_regions` keeps a chain of forty-four lenses. The chain of forty-three, plus the arcs centered at `(0, 43*sqrt(3))` and `(1, 43*sqrt(3))`, from `(0.5, 85*sqrt(3)/2)` to `(0.5, 87*sqrt(3)/2)`, reports forty-four faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of forty-five lenses. Add the arcs centered at `(0, 44*sqrt(3))` and `(1, 44*sqrt(3))`, from `(0.5, 87*sqrt(3)/2)` to `(0.5, 89*sqrt(3)/2)`, to the chain of forty-four. All forty-five faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-forty-four-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
