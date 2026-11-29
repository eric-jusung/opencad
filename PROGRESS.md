# Progress

## Last change

Branch `kernel/sketch-region-forty-eight-chain`. PR: https://github.com/eric-jusung/opencad/pull/175 (base `kernel/sketch-region-forty-seven-chain`).

`cad_sketch_extract_regions` keeps a chain of forty-eight lenses. The chain of forty-seven, plus the arcs centered at `(0, 47*sqrt(3))` and `(1, 47*sqrt(3))`, from `(0.5, 93*sqrt(3)/2)` to `(0.5, 95*sqrt(3)/2)`, reports forty-eight faces of area 2*pi/3 - sqrt(3)/2.

Test: `kernel-zig/tests/test_wave13_features.zig` (4 passed).

## Next action

`cad_sketch_extract_regions` drops a chain of forty-nine lenses. Add the arcs centered at `(0, 48*sqrt(3))` and `(1, 48*sqrt(3))`, from `(0.5, 95*sqrt(3)/2)` to `(0.5, 97*sqrt(3)/2)`, to the chain of forty-eight. All forty-nine faces should have area 2*pi/3 - sqrt(3)/2. Keep it on its own branch stacked on `kernel/sketch-region-forty-eight-chain`. Do not merge `main`. Do not change `abi/cad_kernel.h`.
