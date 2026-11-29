# Tasks

## Done

- [x] Fork and local toolchain (Zig 0.17.0, `npm ci`, kernel and studio build).
- [x] CDML `<repeat>` expands to rigid copies and a boolean union. Source solid is not aliased.
- [x] CDML `<if expr="...">` evaluates children only when the expression is non-negative. `<else>` runs otherwise.
- [x] CDML `<for var="i" from="0" to="n">` repeats child elements on an inclusive range and restores the index.
- [x] `cad_hlr_section_view` slices the solid with the supplied plane. A missed plane has area 0.
- [x] `cad_op_thread` cuts a helical groove. The 1000 mm³ box loses material; the pass-through stub does not.
- [x] CDML `<svg>` exports the section of the document solid. A missed plane writes no visible curves.
- [x] CDML `<while>` repeats while the predicate is non-negative and stops at `max`. The index is restored.
- [x] CDML `<dxf>` writes that same section. A missed plane has a header and no LINE entities.
- [x] `cad_hlr_project_view` projects the solid's silhouette. A 10×10×4 box at x = 40 is not the fixed 50×30×20 view.
- [x] `cad_hlr_auxiliary_view` projects along the supplied direction. Along +X the x = 40 offset disappears; along +Z it stays.
- [x] `cad_hlr_detail_view` keeps curves that meet the circle and scales them about its center.
- [x] `cad_op_hole_wizard` cuts a cylinder. A counterbore and a countersink remove more than the plain hole.
- [x] `cad_op_split_body` cuts a solid on a plane. A midplane split of the 1000 mm³ box yields two 500 mm³ halves.
- [x] `cad_sketch_pattern_2d` repeats a wire on a grid and around a center. The stub returned no wires.
- [x] `cad_sketch_offset_wire` shifts a wire to the left of its direction. A closed loop's corners stay joined.
- [x] `cad_sketch_trim_curve` removes the line or arc with the given id. A finite click is required.
- [x] `cad_sketch_boolean_2d` intersects, unions, and subtracts two closed wires. The overlap of two 10 mm squares is 5 mm across.
- [x] `cad_op_extrude_wire` extrudes a closed line loop along the direction. A 10 mm square is not a 2×2 box.
- [x] `cad_op_revolve_wire` revolves a closed line loop around the axis. A radius-2-to-4 profile is not the fixed radius-1.5 cylinder.
- [x] `cad_op_sweep_wire` sweeps a closed profile along a 3D path. A 10 mm square along a 20 mm path is not the fixed 1×1×5 box.
- [x] `cad_op_loft_wires` lofts between section wires. A 10 mm square to a 2 mm square is not the fixed 2×2×3 box.
- [x] `cad_sketch3d_get_dof` counts equations by constraint type. One point with `AlongX` has 1 degree of freedom.
- [x] `cad_dag_evaluate` extrudes a 2 mm square along the feature direction. Distance 10 along +X is 10 mm in x and 2 mm in z.
- [x] `cad_dag_evaluate` revolves the default profile around the feature axis. A full turn reaches radius 8, not the fixed radius-1 cylinder.
- [x] `cad_dag_evaluate` unions and cuts the parent feature with the tool feature. A missing tool returns invalid arguments.
- [x] `cad_dag_evaluate` splits the parent on the feature plane and keeps the positive half. A plane at z = 100 keeps an empty solid.
- [x] `cad_dag_evaluate` cuts a hole at the feature position. A hole outside the parent leaves the solid unchanged.
- [x] `cad_dag_evaluate` cuts a helical groove when the thread is modeled. A thread that misses the parent leaves the solid unchanged.
- [x] `cad_dag_evaluate` rounds the parent's convex edges by the fillet radius. The sharp corner of the 40 mm³ bar is gone.
- [x] `cad_dag_evaluate` bevels the parent's convex edges by the chamfer distance. The cut is flat, not a circular arc.
- [x] `cad_dag_evaluate` hollows the parent by the shell thickness. An inward wall keeps the outer corner and adds an inner one.
- [x] `cad_dag_evaluate` drafts side faces about the neutral plane. A 0.1 rad draft leaves the bottom and moves the top out.
- [x] `cad_dag_evaluate` records a datum plane. A draft with no neutral normal uses that plane.
- [x] `cad_dag_evaluate` records a datum axis. A revolve with a zero axis uses that axis.
- [x] `cad_dag_evaluate` returns invalid arguments when no feature produces a solid. A datum-only graph does not become a 2×2×2 box.
- [x] `cad_dag_evaluate` honors `bool_mode` on an extrude. `Add` unions with the parent.
- [x] `cad_dag_evaluate` honors `bool_mode` on a revolve. `Add` unions the tube with the parent.
- [x] `cad_dag_evaluate` records a sketch square. An extrude whose parent is that sketch uses it. A 6 mm sketch extruded 10 mm encloses 360 mm³.
- [x] `cad_dag_evaluate` revolves a parent sketch when the revolve names an axis. A 6 mm square is 6 mm tall and stays inside radius 6.
- [x] A revolve whose axis is a datum uses a sketch on a later parent. A datum through z = 10 and a 6 mm sketch stand from z = 10 to 16.
- [x] An extrude reads a sketch from any parent. `Add` with a solid first and a 6 mm sketch second encloses more than 300 mm³.
- [x] A sketch square starts at the direction field. Direction `(0, 4, 0)` extruded along +Z starts at x = 4.
- [x] A datum plane of type Angle rotates its normal toward +X. π/2 from +Z becomes +X, and a pull-+X draft moves both ends of the y = -2 face.
- [x] A datum plane of type Midplane passes through the parent bbox center. The bar's +Z midplane is z = 5, so a 0.1 rad draft pulls the bottom to about x = 1.5 and the top to about x = 2.5.
- [x] A datum plane of type Tangent sits on the parent's far face along the normal. The bar's +Z tangent is z = 10, so a 0.1 rad draft leaves the top near x = 2 and pulls the bottom to about x = 1.
- [x] `cad_dag_evaluate` opens the shell face closest to +Z when `open_face_count` is greater than zero. The top cap at z = 10 is gone. The side walls still meet at `(0, -2, 10)`.
- [x] An open shell joins the outer loop to the inner loop. An inward 0.3 mm opening has a triangle from z = 10 to z = 9.7.
- [x] `cad_dag_evaluate` drafts only the face closest to +Y when `draft_face_count` is greater than zero. The top of that face passes y = 0.5 and the top's x stays at 2.
- [x] `cad_dag_evaluate` fillets only the vertical edge at `(0, -2)` when `target_topo_count` is greater than zero. A 0.4 mm fillet moves that corner and leaves `(2, 0, 0)`.
- [x] `cad_dag_evaluate` chamfers only the vertical edge at `(0, -2)` when `target_topo_count` is greater than zero. A 0.4 mm chamfer leaves `(2, 0, 0)` and puts a vertex on `(0.2, -1.8, 5)`.
- [x] `cad_dag_evaluate` chamfers the vertical edge at `(2, 0)` when the first `target_topo_ids` entry is non-zero. A 0.4 mm chamfer leaves `(0, -2, 0)` and puts a vertex on `(1.8, -0.2, 5)`.
- [x] `cad_dag_evaluate` fillets the vertical edge at `(2, 0)` when the first `target_topo_ids` entry is non-zero. A 0.4 mm fillet leaves `(0, -2, 0)` and moves `(2, 0, 0)`.
- [x] `cad_dag_evaluate` drafts the face closest to -Y when the first `draft_face_ids` entry is non-zero. A 0.1 rad draft moves that face's top past y = -2.5 and leaves the top's x at 2 and its max y at 0.
- [x] `cad_dag_evaluate` opens the shell face closest to -Z when the first `open_face_ids` entry is non-zero. An inward 0.3 mm shell keeps the top and drops the bottom.
- [x] `cad_sketch_boolean_2d` subtract of a cutter inside the subject keeps the cutter edge. A 10 mm square minus a 2 mm square keeps `(0, 0)`–`(10, 0)` and `(4, 4)`–`(6, 4)`.
- [x] `cad_sketch_boolean_2d` union of two disjoint squares keeps each loop. A 10 mm square union a 2 mm square at `(20, 20)` keeps `(0, 0)`–`(10, 0)` and `(20, 20)`–`(22, 20)`.
- [x] `cad_op_loft_wires` inserts a ring at z = 0.5 when continuity is greater than zero. Two identical 2 mm squares then have a vertex there whose x exceeds 2.2.
- [x] `cad_op_loft_wires` scales the mid ring by 2 when continuity is 2. The mid-ring x of two identical 2 mm squares exceeds 2.8, and continuity 1 stays under 2.6.
- [x] `solid_revolve_profile` caps a partial turn. A half turn about +Z has a triangle on x = 0, and a full turn does not.
- [x] `cad_sketch_trim_curve` shortens a bound line to the click. A line from `(0, 0)` to `(10, 0)` clicked at `(6, 0)` stays one line ending at `(6, 0)`.
- [x] `cad_sketch_trim_curve` shortens a bound arc to the click. A unit quarter-circle clicked at `(0.5, sqrt(3)/2)` stays one arc and its end moves there.
- [x] `cad_sketch_fillet_2d` keeps both tangents of a shared corner. A radius-2 fillet leaves points at `(0, 2)` and `(2, 0)`.
- [x] `cad_sketch_fillet_2d` stores the fillet center. A radius-2 fillet leaves a point at `(2, 2)` and the arc's center id names it.
- [x] `cad_sketch_chamfer_2d` keeps both setbacks of a shared corner. A distance-3 chamfer leaves points at `(0, 3)` and `(3, 0)`.
- [x] `cad_sketch_chamfer_2d` adds the segment that joins the two setbacks. A distance-3 chamfer grows the line count from 2 to 3 and includes a line from `(0, 3)` to `(3, 0)`.
- [x] `cad_sketch_extract_regions` measures a bound point table. A 4 by 6 rectangle reports area 24. With no table bound, the area stays 100.
- [x] `cad_sketch_extract_regions` chains lines by shared endpoints. A 4 by 6 rectangle listed out of array order still reports area 24.
- [x] `cad_sketch_extract_regions` follows an edge stored backward. A 4 by 6 rectangle whose left edge runs from `(0, 0)` to `(0, 6)` reports area 24.
- [x] `cad_sketch_extract_regions` emits one region per disjoint chain. A 4 by 6 rectangle and a separate 2 by 2 square report areas 24 and 4.
- [x] `cad_sketch_extract_regions` marks a loop inside another loop as a hole. A 2 by 2 square from `(1, 1)` to `(3, 3)` has `is_outer` 0, and the rectangle stays area 24.
- [x] `cad_sketch_extract_regions` keeps an even nesting depth outer. A 1 by 1 square inside the 2 by 2 hole has `is_outer` 1 and area 1.
- [x] `cad_sketch_extract_regions` turns a full-circle arc into a region. Radius 1 with no lines reports one outer region of area pi.
- [x] `cad_sketch_extract_regions` marks a smaller concentric circle as a hole. Radius 1 inside radius 2 has `is_outer` 0 and area pi. The outer circle stays area `4 * pi`.
- [x] `cad_sketch_extract_regions` keeps a circle outer when it crosses a polygon. A radius-10 circle at `(2, 3)` stays `is_outer` 1. A radius-0.5 circle there stays a hole, and the rectangle stays area 24.
- [x] `cad_sketch_extract_regions` ignores a construction circle. A radius-1 arc with `is_construction` 1 reports no region. A normal circle still reports area pi.
- [x] `cad_sketch_extract_regions` ignores construction lines. A 4 by 6 rectangle of construction lines reports no region. A normal rectangle still reports area 24.
- [x] `cad_sketch_extract_regions` drops an open chain. A 4 by 6 rectangle with a construction closing line reports no region. A closed rectangle still reports area 24.
- [x] `cad_sketch_extract_regions` treats an arc as a full circle when its ends share a place. Radius 1 from id 1 to id 2, both at `(0, 0)`, reports area pi.
- [x] `cad_sketch_extract_regions` closes a line chain when the free end shares the start's place. A 4 by 6 rectangle ending at id 5 and starting at id 1, both `(0, 0)`, reports area 24.
- [x] `cad_sketch_extract_regions` joins the next line when the corner is the same place. A right side starting at id 6 `(4, 0)` after a bottom ending at id 2 `(4, 0)` reports area 24.
- [x] `cad_sketch_extract_regions` skips a spur that does not close. A spur from `(4, 0)` to `(5, 0)` listed before the right side leaves the 4 by 6 rectangle at area 24.
- [x] `cad_sketch_extract_regions` keeps the closed path with the larger area. A shortcut from `(4, 0)` to `(0, 6)` closes a triangle of area 12, and the 4 by 6 rectangle remains the region, area 24.
- [x] `cad_sketch_extract_regions` reports both faces of a split rectangle. A shortcut from `(4, 0)` to `(0, 6)` yields two regions of area 12.
- [x] `cad_sketch_extract_regions` splits an edge at an interior junction. A line from `(2, 0)` to `(2, 6)` divides a 4 by 6 rectangle into two faces of area 12.
- [x] `cad_sketch_extract_regions` splits crossing lines. Two diagonals of a 4 by 6 rectangle meet at `(2, 3)` and report four faces of area 6.
- [x] `cad_sketch_extract_regions` splits a circle along a diameter. A radius-1 circle at the origin plus a line from `(0, -1)` to `(0, 1)` reports two faces of area pi/2.
- [x] `cad_sketch_extract_regions` splits a circle along every diameter. A second diameter from `(-1, 0)` to `(1, 0)` reports four faces of area pi/4.
- [x] `cad_sketch_extract_regions` splits a circle along a chord that misses the center. A line from `(1, 0)` to `(0, 1)` reports areas pi/4 - 1/2 and 3*pi/4 + 1/2.

## Next
- [ ] `cad_sketch_extract_regions` ignores a line that crosses a circle when the endpoints are outside it. A line from `(-2, 0)` to `(2, 0)` across a radius-1 circle leaves one region of area pi. The crossings are a diameter, so the two faces should each report area pi/2. Do not change `abi/cad_kernel.h`.

## Not in scope

Paid services, merging `main` without an explicit request, and breaking `abi/cad_kernel.h`.
