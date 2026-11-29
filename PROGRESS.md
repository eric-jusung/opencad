# Progress

## Last change

Branch `kernel/cdml-repeat`. PR: https://github.com/eric-jusung/opencad/pull/1

`<repeat count ref>` used to store the source handle under the repeat id. It now builds one rigid copy per index (`p' = R p + t`), unions those copies, and leaves the source solid in place. Loop index `i` is visible only while transform expressions run.

Test: `kernel-zig/tests/test_cdml_repeat.zig` (2 passed).

- 10×10×10 box volume stays 1000.
- Two copies translated by `i * 40` have volume 2000, span x from below 1 to above 40, and stay 2-manifold.
- A missing `ref` returns `0x0104`.

## Next action

Implement CDML `<if expr="...">` as the next task in `TASKS.md`. Do not start from `main` until this branch is merged, or branch again from `main` and leave this PR independent.
