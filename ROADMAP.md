# OpenCAD roadmap

Source of truth for product direction is the upstream README plus `docs/reference/cdml-spec.md`. This file is the execution order for the fork.

## Now

1. Make documented CDML behavior real where the evaluator still stubs it.
2. Procedural CDML: `<repeat>`, `<if>` / `<else>`, and `<for>` are done. Next control form is `<while>` with an explicit iteration cap.
3. Keep the C ABI in `abi/cad_kernel.h` stable. New behavior goes through CDML first.

## Next

1. CDML `<svg>` writes a section drawing of the document solid through `kernel-zig/src/cam_hlr`. DXF can follow the same plane.
2. Section views: `cad_hlr_section_view` slices the solid on the supplied plane.
3. `cad_op_thread` subtracts a helical groove when the thread is modeled. A cosmetic thread (`is_modeled = 0`) still returns the input solid.

## Later

Blender, FreeCAD, and KiCad exchange. No production deploy from this agent.
