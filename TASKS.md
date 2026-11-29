# Tasks

## Done

- [x] Fork and local toolchain (Zig 0.17.0, `npm ci`, kernel and studio build).
- [x] CDML `<repeat>` expands to rigid copies and a boolean union. Source solid is not aliased.

## Next

- [ ] CDML `<if expr="...">` evaluates its children only when the expression is non-negative. Add a kernel test that a solid inside a false branch is absent and a true branch is present.
- [ ] CDML `<for var="i" from="0" to="n">` binds `i` and repeats child elements, with the index restored afterwards.
- [ ] `cad_hlr_section_view` uses the supplied plane instead of ignoring it.
- [ ] `cad_op_thread` performs a helical cut. Leave it unimplemented until a volume test fails on the stub and passes on the cut.

## Not in scope

Paid services, merging `main` without an explicit request, and breaking `abi/cad_kernel.h`.
