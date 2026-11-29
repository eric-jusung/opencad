# Progress

## Last change

Branch `kernel/cdml-if`. PR: https://github.com/eric-jusung/opencad/pull/2 (base `kernel/cdml-repeat`).

`<if expr="...">` evaluates its children when the expression is finite and `>= 0`. A negative value skips those children and evaluates the `<else>` child instead. A false branch is not evaluated, so a broken solid inside it does not fail the document.

Tests: `kernel-zig/tests/test_cdml_if.zig` (2 passed) and `kernel-zig/tests/test_cdml_repeat.zig` (2 passed).

- True branch builds the 10×10×10 box. Its `<else>` assert does not run.
- False branch contains a failing assert and a `ghost` solid. Neither is applied. The `<else>` probe reads the box volume as 1000.
- `<if>` without `expr` returns `0x0104`.

## Next action

Implement CDML `<for var="i" from="0" to="n">` from `TASKS.md`. Keep that work on its own branch stacked on `kernel/cdml-if`.
