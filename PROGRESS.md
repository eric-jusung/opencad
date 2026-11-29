# Progress

## Last change

Branch `kernel/sketch-region-forty-six-chain`. PR: https://github.com/eric-jusung/opencad/pull/173 (base `kernel/sketch-region-forty-five-chain`).

`cad_sketch_extract_regions` keeps a chain of forty-six lenses. The chain of forty-five, plus the arcs centered at `(0, 45*sqrt(3))` and `(1, 45*sqrt(3))`, from `(0.5, 89*sqrt(3)/2)` to `(0.5, 91*sqrt(3)/2)`, reports forty-six faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of forty-seven lenses. Add the arcs centered at `(0, 46*sqrt(3))` and `(1, 46*sqrt(3))`, from `(0.5, 91*sqrt(3)/2)` to `(0.5, 93*sqrt(3)/2)`, to the chain of forty-six. All forty-seven faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-forty-six-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
