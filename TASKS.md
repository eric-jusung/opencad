# Tasks

## Done

- [x] Fork and local toolchain (Zig 0.17.0, `npm ci`, kernel and studio build).
- [x] CDML `<repeat>` expands to rigid copies and a boolean union. Source solid is not aliased.
- [x] CDML `<if expr="...">` evaluates children only when the expression is non-negative. `<else>` runs otherwise.
- [x] CDML `<for var="i" from="0" to="n">` repeats child elements on an inclusive range and restores the index.
- [x] `cad_hlr_section_view` slices the solid with the supplied plane. A missed plane has area 0.

## Next
- [ ] `cad_op_thread` performs a helical cut. Leave it unimplemented until a volume test fails on the stub and passes on the cut.

## Not in scope

Paid services, merging `main` without an explicit request, and breaking `abi/cad_kernel.h`.
