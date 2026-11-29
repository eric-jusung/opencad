# OpenCAD roadmap

Source of truth for product direction is the upstream README plus `docs/reference/cdml-spec.md`. This file is the execution order for the fork.

## Now

1. Make documented CDML behavior real where the evaluator still stubs it.
2. Procedural CDML: `<repeat>`, `<if>` / `<else>`, and `<for>` are done. Next control form is `<while>` only if a bound on iterations stays explicit.
3. Keep the C ABI in `abi/cad_kernel.h` stable. New behavior goes through CDML first.

## Next

1. 2D drawing export already has SVG/DXF modules under `kernel-zig/src/cam_hlr`. Wire one verified CDML path through them.
2. Section views: `cad_hlr_section_view` currently ignores the plane and calls the plain projection.
3. `cad_op_thread` is still a pass-through. Do not mark it done until a helical cut changes volume.

## Later

Blender, FreeCAD, and KiCad exchange. No production deploy from this agent.
