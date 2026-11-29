# OpenCAD roadmap

Source of truth for product direction is the upstream README plus `docs/reference/cdml-spec.md`. This file is the execution order for the fork.

## Now

1. Make documented CDML behavior real where the evaluator still stubs it.
2. Procedural CDML: `<repeat>`, `<if>` / `<else>`, `<for>`, and `<while max>` are done.
3. Keep the C ABI in `abi/cad_kernel.h` stable. New behavior goes through CDML first.

## Next

1. CDML `<svg>` and `<dxf>` write a section drawing of the document solid through `kernel-zig/src/cam_hlr`.
2. Section views slice the supplied plane. Plain views project the solid silhouette. Auxiliary views follow the supplied direction. Detail views keep the circle and scale it.
3. `cad_op_thread` subtracts a helical groove when the thread is modeled. `cad_op_hole_wizard` subtracts a cylinder. `cad_op_split_body` cuts the solid into the two half-spaces of a plane. `cad_sketch_pattern_2d` repeats a 2D wire on a grid or about a center. `cad_sketch_offset_wire` moves a wire to the left of its direction. `cad_sketch_trim_curve` removes the curve with the given id. `cad_sketch_boolean_2d` intersects, unions, and subtracts two closed wires. `cad_op_extrude_wire` extrudes a closed line loop along the supplied direction. `cad_op_revolve_wire` revolves a closed line loop around the supplied axis. `cad_op_sweep_wire` sweeps a closed profile along a 3D path. `cad_op_loft_wires` joins closed sections with a ruled surface. `cad_sketch3d_get_dof` counts equations from the constraint type. `cad_dag_evaluate` extrudes a 2 mm square along the feature direction, revolves the default profile around the feature axis, combines two features with a boolean, splits a parent on the feature plane, cuts a hole at the feature position, cuts a helical groove when a thread is modeled, rounds convex edges by the fillet radius, bevels them by the chamfer distance, hollows a parent by the shell thickness, drafts side faces about a neutral plane, records a datum plane for a later draft, records a datum axis for a later revolve, returns invalid arguments when no feature produces a solid, an extrude with `Add`, `Cut`, or `Intersect` combines with its parent, a revolve does the same, an extrude uses a parent sketch square, and a revolve of that sketch uses the square as radius and height, including when the axis is a datum on another parent. An extrude reads a sketch from any parent, so `Add` can union a later sketch with a solid. The sketch square starts at the direction field. An Angle datum rotates its normal toward world +X. A Midplane datum passes through the parent solid's bounding-box center. A Tangent datum sits on the parent's far face along the normal. A shell with `open_face_count` greater than zero leaves the face closest to +Z open and joins the outer loop to the inner loop. A draft with `draft_face_count` greater than zero tilts only the face closest to +Y. A fillet with `target_topo_count` greater than zero rounds only the vertical edge at the minimum corner. A chamfer with that count bevels only the same edge, and a non-zero first target id bevels the opposite vertical edge instead. A fillet uses the same id to round that opposite edge. A draft with a non-zero first face id tilts the face closest to -Y. A shell with a non-zero first open-face id opens the face closest to -Z. A sketch subtract of a cutter inside the subject keeps the cutter loop. A sketch union of two disjoint squares keeps both loops. A loft with continuity above zero inserts a wider ring halfway between the sections, and continuity 2 scales that ring farther than continuity 1. A partial revolve caps both end faces.

## Later

Blender, FreeCAD, and KiCad exchange. No production deploy from this agent.
