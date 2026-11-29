# Progress

## Last change

Branch `kernel/cdml-for`. PR: https://github.com/eric-jusung/opencad/pull/3 (base `kernel/cdml-if`).

`<for var from to>` repeats its children on an inclusive integer range and restores the index variable afterwards. `from="0" to="1"` builds the box at `i = 0` and then replaces it at `i = 1`, so the surviving solid is translated by 40 mm. A document variable `i = 7` is visible again after the loop.

Test: `kernel-zig/tests/test_cdml_for.zig` (2 passed). A range of more than 64 steps returns `0x0202`.

## Next action

`cad_hlr_section_view` still ignores the cutting plane. Give it the supplied plane and a test that the ignored-plane stub fails. Keep that work on its own branch stacked on `kernel/cdml-for`.
