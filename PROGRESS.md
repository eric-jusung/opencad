# Progress

## Last change

Branch `kernel/sketch-region-forty-seven-chain`. PR: https://github.com/eric-jusung/opencad/pull/174 (base `kernel/sketch-region-forty-six-chain`).

`cad_sketch_extract_regions` keeps a chain of forty-seven lenses. The chain of forty-six, plus the arcs centered at `(0, 46*sqrt(3))` and `(1, 46*sqrt(3))`, from `(0.5, 91*sqrt(3)/2)` to `(0.5, 93*sqrt(3)/2)`, reports forty-seven faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of forty-eight lenses. Add the arcs centered at `(0, 47*sqrt(3))` and `(1, 47*sqrt(3))`, from `(0.5, 93*sqrt(3)/2)` to `(0.5, 95*sqrt(3)/2)`, to the chain of forty-seven. All forty-eight faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-forty-seven-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
