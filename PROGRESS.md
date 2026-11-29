# Progress

## Last change

Branch `kernel/sketch-region-forty-five-chain`. PR: https://github.com/eric-jusung/opencad/pull/172 (base `kernel/sketch-region-forty-four-chain`).

`cad_sketch_extract_regions` keeps a chain of forty-five lenses. The chain of forty-four, plus the arcs centered at `(0, 44*sqrt(3))` and `(1, 44*sqrt(3))`, from `(0.5, 87*sqrt(3)/2)` to `(0.5, 89*sqrt(3)/2)`, reports forty-five faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of forty-six lenses. Add the arcs centered at `(0, 45*sqrt(3))` and `(1, 45*sqrt(3))`, from `(0.5, 89*sqrt(3)/2)` to `(0.5, 91*sqrt(3)/2)`, to the chain of forty-five. All forty-six faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-forty-five-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
