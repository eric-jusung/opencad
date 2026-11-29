# Decisions

## 2026-11-30 — `<repeat>` pose and ownership

CDML §11.3 says `<repeat>` expands to a union of transformed copies. The evaluator now does that.

- Pose is `p' = R(axis, angle) p + translation`. Rotation is about the origin, then translation is applied. That matches a hole at the origin placed on a bolt circle.
- `count` is rounded to an integer and must lie in `[1, 64]`.
- The index variable is `i`. A document variable with the same name is restored after the expansion.
- Copies and intermediate unions live in `scratch_solids`. The final solid is stored under the repeat `id`. The `ref` solid is not mutated and is not freed when the repeat is freed.
- The C ABI is unchanged.

## 2026-11-30 — `<if>` predicate

`<if expr="...">` uses the same sign rule as `<assert>`: a finite value `>= 0` is true, a negative value is false. Zero keeps the branch. Non-finite values return `ERR_EXPR_NAN_INF`. An undefined expression returns `ERR_UNDEFINED_REF` and is not treated as false.

`<else>` is a child of `<if>`, not a sibling. The false branch is not evaluated at all. Nested `<if>` elements are evaluated by the same body walker.

## 2026-11-30 — `<for>` range

`<for var="..." from="..." to="...">` walks an inclusive integer range. `from="0" to="1"` runs the body twice, with the index at 0 and then 1. The bounds are rounded and evaluated once, before the loop. A descending range runs zero times. More than 64 steps returns `ERR_EXPR_NAN_INF`.

The named variable is restored to its previous value after the loop, including the case where the document did not declare it. The same body walker used by `<if>` evaluates each child, so `<for>` can contain `<if>`, `<repeat>`, and solids.

## 2026-11-30 — section plane

`cad_hlr_section_view` slices the B-rep triangle mesh. The normal points toward the removed half-space and is normalized; a zero normal returns `InvalidArguments`. A missing solid or plane does too.

Cut edges are the triangle/plane intersections. An edge shared by two faces that both lie in the plane is interior and is dropped. Every other edge is boundary. Loops are chained in a plane basis and the reported area is the sum of absolute shoelace areas. A miss is area 0 with no curves.

`projectBox` is unchanged. `projectSectionView` now builds the box mesh and uses the same slicer, so the plane is no longer discarded. The C ABI header is unchanged. The drawing is published through the same cache as `cad_hlr_project_view`.

## 2026-11-30 — helical thread

`cad_op_thread` with `is_modeled = 0` still returns the input solid. With `is_modeled` set, it builds a closed helical prism of the given diameter, pitch, and length and subtracts that prism from the solid. A non-positive diameter, pitch, or length returns `InvalidArguments`.

The prism is the cutter. Subtracting it from a box that contains the helix reduces the enclosed volume. The C ABI header is unchanged.

## 2026-11-30 — hole wizard

`cad_op_hole_wizard` subtracts a closed cylinder of `diameter` and `depth` starting at `position` along `normal`. Counterbore subtracts a second, wider cylinder. Countersink subtracts a frustum whose angle is `csink_angle_deg`. A tapped hole cuts the plain cylinder. A non-positive diameter or depth, or a zero normal, returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — split plane

`cad_op_split_body` clips each triangle to one half-space and caps the cut with the section loop. The normal points into the positive piece. A solid entirely on one side yields that solid on that side and an empty solid on the other. A zero normal or a missing plane returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — CDML SVG section

`<svg>` and `<dxf>` in `<exports>` share one section of the named solid. `plane-point` and `plane-normal` are three numbers. The text is stored on the document as `last_svg` or `last_dxf`. A missing target or plane returns `ERR_UNDEFINED_REF`. A zero normal returns `ERR_EXPR_NAN_INF`. A plane that misses the solid still writes the file, with no visible curves and no DXF LINE entities. The C ABI header is unchanged.

## 2026-11-30 — `<while>` cap

`<while var="..." expr="..." max="...">` uses the same sign rule as `<if>`. The index is bound before the predicate is read, so the predicate can mention the index. A negative predicate stops the loop. `max` is required and is the most iterations that will run. `max` above 64 returns `ERR_EXPR_NAN_INF`. The named variable is restored afterwards.

## 2026-11-30 — mesh projection

`cad_hlr_project_view` projects the B-rep mesh. An edge is visible when the two adjacent faces are not on the same side of the view direction, so a face diagonal stays hidden and the outline is kept. Front looks along +Z, top along +Y, right along +X, isometric along (1, -1, 1). Custom uses `camera_dir`. A missing mesh returns `InvalidArguments`. `projectBox` is unchanged. The C ABI header is unchanged.

## 2026-11-30 — auxiliary direction

`cad_hlr_auxiliary_view` builds an orthonormal frame whose look direction is the supplied normal, then projects the mesh with that custom frame. A zero or missing normal returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — detail circle

`cad_hlr_detail_view` projects the mesh, keeps every curve whose segment comes within `radius` of `center`, and scales those curves about the center by `scale`. A missing center, or a radius or scale that is not positive, returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — sketch pattern

`cad_sketch_pattern_2d` copies the wire. Type 0 is a `count_x` by `count_y` grid, including the seed at the origin of the pattern. Type 1 rotates `count_x` copies about the center by `total_angle / count`, so a full turn does not place the last copy on the first. More than 64 copies, a zero count, or an unknown type returns `InvalidArguments`. Copied segment arrays are released with `cad_sketch_pattern_free`. Weights and knots still alias the source wire. The C ABI header is unchanged.

## 2026-11-30 — sketch offset

`cad_sketch_offset_wire` moves a wire to the left of its direction by `distance`. An open line keeps its length and shifts both endpoints. A closed chain of lines uses the corner bisector, so a counterclockwise loop moves inward. A circle grows its radius by the same distance. A missing wire or a non-finite distance returns `InvalidArguments`. The new segments are released with `cad_sketch_offset_free`. The C ABI header is unchanged.

## 2026-11-30 — sketch trim

`cad_sketch_trim_curve` removes the line or arc whose id is `curve_id` and compacts that array. A sketch line stores point ids, not coordinates, and this entry does not receive the point array, so the trim cannot clip a segment to the click. The click must still be finite. An unknown id returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — sketch boolean

`cad_sketch_boolean_2d` combines two closed line wires. Intersect clips A by B. Union and subtract keep vertices that lie outside the other loop and add the points where the edges cross, then order them around the centroid. The loops are treated as convex. A cutter that sits fully inside the subject, with no edge crossing, is not cut out as a hole. Fewer than three segments, or a missing wire, returns `InvalidArguments`. The result is released with `cad_sketch_boolean_free`. The C ABI header is unchanged.

## 2026-11-30 — wire extrude

`cad_op_extrude_wire` extrudes a closed line loop along `dir` by `depth`. Profile x and y are placed in the plane perpendicular to that direction, so a 10 mm square stays 10 mm wide and the thickness follows the direction. A zero or missing direction returns `InvalidArguments`. A circle or arc still uses the cylinder path. The C ABI header is unchanged.

## 2026-11-30 — wire revolve

`cad_op_revolve_wire` revolves a closed line loop around the supplied axis. Profile x is the distance from the axis and profile y runs along it. A full turn uses 24 steps. A rectangle from radius 2 to 4 and height 6 becomes a tube of about 226 mm³, shifted by the axis origin. A zero axis, a missing wire, or a non-positive angle returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — wire sweep

`cad_op_sweep_wire` places the closed profile in the plane perpendicular to the path tangent and joins the stations. The frame is carried along the polyline so a bend does not flip the profile. An open path is capped at both ends. A 10 mm square swept 20 mm along Z has volume 2000 mm³. A path of fewer than two points, or a missing wire, returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — loft

`cad_op_loft_wires` builds a ruled solid between closed line sections. Section i lies in the plane z = i. Two 10 mm squares are 100 mm³ and 1 mm tall. A 10 mm square lofted to a 2 mm square is about 41 mm³, so the second section changes the volume. `continuity` is accepted and does not change the ruled surface. Fewer than two sections returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — 3D sketch degrees of freedom

`cad_sketch3d_get_dof` counts equations from the constraint type. A point has 3 coordinates. `AlongX`, `AlongY`, and `AlongZ` each remove the two coordinates perpendicular to that axis, so one point with `AlongX` has 1 degree of freedom. `OnPlane`, `Distance`, `Tangent`, and `Perpendicular` each remove one. The C ABI header is unchanged.

## 2026-11-30 — DAG extrude direction

`cad_dag_evaluate` extrudes a 2 mm square along the feature direction by `distance`. A zero direction is treated as +Z. `symmetric` centers that length on the origin. An extrude of 10 mm along +X is 10 mm in x and 2 mm in z. The C ABI header is unchanged.

## 2026-11-30 — DAG revolve

`cad_dag_evaluate` revolves the default profile, radius 5 to 8 and height -2 to 2, around the feature axis by `angle_rad`. A full turn about an axis through z = 10 stands from z = 8 to z = 12 and reaches radius 8. A half turn does not close the ring. A zero axis or a non-positive angle returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — DAG boolean

`cad_dag_evaluate` combines the parent feature and the tool feature. Union of a bar from z = 0 to 10 with the same bar centered on the origin spans z = -5 to 10. Cutting the first bar with the second drops its enclosed volume from 40 mm³ to about 26 mm³ and keeps the parent's z range. A missing parent or tool returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — DAG split

`cad_dag_evaluate` cuts the parent solid with the feature plane and keeps the half-space the normal points into. A bar from z = 0 to 10 cut at z = 5 along +Z keeps z = 5 to 10, about 20 mm³. A plane at z = 100 keeps an empty solid. A zero normal or a missing parent returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — DAG hole

`cad_dag_evaluate` cuts the parent with the hole wizard at the feature position. A 1 mm hole through the center of the 40 mm³ bar leaves between 28 mm³ and 36 mm³. A hole outside the bar leaves the bar. A zero diameter, a zero direction, or a missing parent returns `InvalidArguments`. DAG extrude and revolve meshes take their ids from the same counter as hole tools, so the tool does not overwrite the parent. The C ABI header is unchanged.

## 2026-11-30 — DAG thread

`cad_dag_evaluate` cuts a helical groove when the thread is modeled. A diameter-1 thread about the center of the 40 mm³ bar leaves about 36 mm³. A thread whose axis misses the bar leaves the bar. A modeled thread with a non-positive pitch returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — DAG fillet

`cad_dag_evaluate` rounds every convex edge of the parent by `radius`. Flat faces stay on their planes and pull back from each edge. A 0.4 mm fillet of the 40 mm³ bar leaves about 38 mm³ and replaces the sharp corner at (0, -2, 0) with a circular arc. A larger radius removes more. A zero radius, or a radius that consumes a face, returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — DAG chamfer

`cad_dag_evaluate` bevels every convex edge of the parent by `distance`, measured along each face. The new face is flat. A 0.4 mm chamfer of the 40 mm³ bar leaves the flat point (0.2, -1.8, 5) and does not pass through the circular-fillet point. A larger distance removes more. A zero distance, or a distance that consumes a face, returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — DAG shell

`cad_dag_evaluate` hollows the parent by `thickness`. Inward keeps the outer skin and removes a smaller copy. Outward grows a new skin and leaves the original as the cavity. An inward wall of 0.3 mm on the 40 mm³ bar leaves about 22 mm³, keeps the outer corner, and adds an inner corner. A thicker wall leaves more material. A zero thickness, or a thickness that consumes the solid, returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — DAG draft

`cad_dag_evaluate` tilts side faces about the neutral plane along the pull direction. A vertex moves outward by `height * tan(angle)` for each side face that meets it. A 0.1 rad draft of the 40 mm³ bar, neutral at z = 0 and pull +Z, leaves the bottom at x = 2 and moves the top to about x = 3. The enclosed volume is about 94 mm³. A zero angle, a zero pull, or an angle past 1.2 rad returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — DAG datum plane

`cad_dag_evaluate` records a datum plane and shifts its origin by `offset_distance` along the normal. A draft with no neutral normal uses the second parent when that parent is a datum. A datum at z = 5 makes a 0.1 rad draft of the 40 mm³ bar pull the bottom in to about x = 1.5 and the top out to about x = 2.5. A draft with no datum, or a datum with a zero normal, returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — DAG datum axis

`cad_dag_evaluate` records a datum axis. A revolve with a zero axis uses that axis when it is the parent. An axis through z = 10 revolves the default profile from z = 8 to z = 12. An axis along +X makes the solid 4 mm along x and 16 mm across. A revolve with no axis, or an axis with a zero direction, returns `InvalidArguments`. A revolve that already has an axis keeps that axis. The C ABI header is unchanged.

## 2026-11-30 — DAG empty result

`cad_dag_evaluate` returns `InvalidArguments` when no feature produces a solid, and it leaves the output handle at 0. A datum-only graph and a sketch-only graph no longer become a 2×2×2 box. An extrude that does produce a solid is unchanged. The C ABI header is unchanged.

## 2026-11-30 — DAG extrude bool mode

`cad_dag_evaluate` honors `bool_mode` on an extrude. `Add` unions the new solid with the parent, `Cut` subtracts it, and `Intersect` keeps the overlap. `NewBody` still replaces the parent. An added bar along +X keeps the parent's height, so the result spans about 10 mm in both x and z and encloses about 80 mm³. A cut by the centered bar leaves about 26 mm³ of the upright bar. A missing parent returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — DAG revolve bool mode

`cad_dag_evaluate` honors `bool_mode` on a revolve through the same parent combine as an extrude. `Add` unions the tube with the parent, `Cut` subtracts it, and `Intersect` keeps the overlap. `NewBody` still replaces the parent. The default tube sits on z = -2..2. Union with the upright 40 mm³ bar reaches z = 10 and encloses more than 400 mm³. The old path kept only the tube. A revolve that already names an axis does not treat that parent as a datum. A missing parent returns `InvalidArguments`. The C ABI header is unchanged.

## 2026-11-30 — DAG sketch profile

`cad_dag_evaluate` records a sketch as a square. The side length is `params.extrude.distance`, which shares the feature-params union, so the C ABI header stays unchanged. An extrude whose first parent is that sketch uses the square instead of the fixed 2 mm profile. A 6 mm sketch extruded 10 mm encloses 360 mm³ and spans 6 mm in x and y. A non-positive side returns `InvalidArguments`. An extrude with no sketch parent keeps the 2 mm square.

## 2026-11-30 — DAG revolve of a sketch

`cad_dag_evaluate` revolves a parent sketch when the revolve already names an axis. Profile x is the radius and y is the height, so a 6 mm square becomes a cylinder 6 mm tall inside radius 6. The fixed annulus is 4 mm tall and reaches radius 8. A zero axis still uses the first parent as a datum, not as a sketch. A later parent that is a sketch is still the profile, so a datum through z = 10 and a 6 mm sketch stand from z = 10 to 16 inside radius 6. The C ABI header is unchanged.

## 2026-11-30 — DAG extrude of a later sketch

An extrude reads a sketch from any parent, not only the first. `Add` still combines with the first parent, which is the solid. A 6 mm sketch on the second parent, extruded 10 mm and unioned with the 2 mm bar, encloses more than 300 mm³ and spans more than 5 mm in x. The old path kept the 2 mm square, so the union stayed near 40 mm³. The C ABI header is unchanged.

## 2026-11-30 — DAG sketch origin

A sketch square starts at `params.extrude.direction.x` and `direction.y`. The side is still the distance field. Along +Z, profile y becomes world x, so direction `(0, 4, 0)` and side 2 start at x = 4 and stay 2 mm wide. A non-finite origin returns `InvalidArguments`. A zero direction keeps the square at the origin. A revolve uses the same shifted square. The C ABI header is unchanged.

## 2026-11-30 — DAG angle datum

A datum plane of type Angle rotates its normal by `angle_rad` toward world +X. A +Z normal and angle π/2 becomes +X. A 0.1 rad draft with pull +X then moves the y = -2 face out by about 0.2 mm at both the bottom and the top. The x faces stay put because they are parallel to the pull. An ignored angle keeps the +Z plane, so only the top moves, by about 1 mm. A non-finite angle returns `InvalidArguments`. Offset datums are unchanged. The C ABI header is unchanged.

## 2026-11-30 — DAG midplane datum

A datum plane of type Midplane passes through the parent solid's bounding-box center. The 40 mm³ bar runs z = 0..10, so a +Z midplane sits at z = 5. A 0.1 rad draft with pull +Z pulls the bottom in to about x = 1.5 and the top out to about x = 2.5. An origin left at z = 0 leaves the bottom at x = 2 and pushes the top to about x = 3. A missing parent returns `InvalidArguments`. Offset and Angle datums are unchanged. The C ABI header is unchanged.

## 2026-11-30 — DAG tangent datum

A datum plane of type Tangent sits on the parent bounding box's far corner along the normal. The 40 mm³ bar runs z = 0..10, so a +Z tangent sits at z = 10. A 0.1 rad draft with pull +Z leaves the top near x = 2 and pulls the bottom in to about x = 1. An origin left at z = 0 leaves the bottom at x = 2 and pushes the top to about x = 3. A missing parent returns `InvalidArguments`. Midplane, Offset, and Angle datums are unchanged. The C ABI header is unchanged.

## 2026-11-30 — DAG open shell

`cad_dag_evaluate` leaves a face open when `open_face_count` is greater than zero. The omitted face is the one whose outward normal is closest to +Z, on both the copied skin and the offset skin. An inward 0.3 mm shell of the bar then has no triangle on z = 10. The side walls still meet at `(0, -2, 10)`. A closed shell, with the count at zero, keeps that top cap. The C ABI header is unchanged.

## 2026-11-30 — DAG shell rim

An open shell joins the outer loop of the omitted face to the offset loop. For an inward 0.3 mm opening of the bar, a rim triangle has one vertex at z = 10 and another at z = 9.7. Removing the caps alone leaves no such triangle. The top cap stays absent. The C ABI header is unchanged.

## 2026-11-30 — DAG draft face

`cad_dag_evaluate` tilts only the face whose outward normal is closest to +Y when `draft_face_count` is greater than zero. A 0.1 rad draft, neutral at z = 0 and pull +Z, moves that face's top past y = 0.5 and leaves the top's x at 2. Drafting every side face pushes the top to about x = 3. A count of zero still drafts every side face. The C ABI header is unchanged.

## 2026-11-30 — DAG fillet edge

`cad_dag_evaluate` fillets only the vertical edge at the minimum x and y corner when `target_topo_count` is greater than zero. A 0.4 mm fillet replaces that edge with a cylinder, so `(0, -2, 0)` moves and `(2, 0, 0)` stays. Filleting every edge moves `(2, 0, 0)` as well. A count of zero still rounds every convex edge. The C ABI header is unchanged.

## 2026-11-30 — DAG chamfer edge

`cad_dag_evaluate` chamfers only the vertical edge at the minimum x and y corner when `target_topo_count` is greater than zero. A 0.4 mm chamfer replaces that edge with a flat bevel whose midpoint is `(0.2, -1.8, 5)`, and `(2, 0, 0)` stays. Chamfering every edge moves `(2, 0, 0)` as well. A count of zero still bevels every convex edge. The C ABI header is unchanged.

## 2026-11-30 — DAG chamfer edge id

`cad_dag_evaluate` chamfers the vertical edge at `(2, 0)` when the first `target_topo_ids` entry is non-zero. A 0.4 mm chamfer leaves `(0, -2, 0)` and puts a vertex on `(1.8, -0.2, 5)`. A zero id still chamfers the minimum corner, whose bevel midpoint is `(0.2, -1.8, 5)`. The C ABI header is unchanged.

## 2026-11-30 — DAG fillet edge id

`cad_dag_evaluate` fillets the vertical edge at `(2, 0)` when the first `target_topo_ids` entry is non-zero. A 0.4 mm fillet leaves `(0, -2, 0)` and moves `(2, 0, 0)`. A zero id still fillets the minimum corner, which moves `(0, -2, 0)` and leaves `(2, 0, 0)`. The C ABI header is unchanged.

## 2026-11-30 — DAG draft face id

`cad_dag_evaluate` tilts the face closest to -Y when the first `draft_face_ids` entry is non-zero. A 0.1 rad draft, neutral at z = 0 and pull +Z, moves that face's top past y = -2.5 and leaves the top's x at 2 and its max y at 0. A zero id still tilts the face closest to +Y, which moves the top past y = 0.5 and leaves y = -2. The C ABI header is unchanged.

## 2026-11-30 — DAG shell bottom

`cad_dag_evaluate` opens the shell face closest to -Z when the first `open_face_ids` entry is non-zero. An inward 0.3 mm shell then has no triangle with all three vertices below z = 0.1, and still has a triangle on z = 10. A zero id still opens the face closest to +Z, which removes the top and keeps the bottom. The C ABI header is unchanged.

## 2026-11-30 — Sketch boolean hole

`cad_sketch_boolean_2d` subtract keeps the cutter loop when every cutter vertex is inside the subject and the edges do not cross. A 10 mm square minus a 2 mm square at its center keeps the edge from `(0, 0)` to `(10, 0)` and the edge from `(4, 4)` to `(6, 4)`. The previous result had only the subject's corners. Crossing loops still use the outline of outside vertices. The C ABI header is unchanged.

## 2026-11-30 — Sketch boolean disjoint union

`cad_sketch_boolean_2d` union keeps each loop in order when the squares do not overlap and their edges do not cross. A 10 mm square at the origin union a 2 mm square at `(20, 20)` keeps the edge from `(0, 0)` to `(10, 0)` and the edge from `(20, 20)` to `(22, 20)`. Sorting both outlines around one centroid drops those edges. Overlapping unions still use the crossing outline. The C ABI header is unchanged.

## 2026-11-30 — Loft continuity

`cad_op_loft_wires` inserts a ring at z = 0.5 when `continuity` is greater than zero. The ring is the section average, scaled by 1.5 about its centroid. Two identical 2 mm squares then have a vertex at z = 0.5 whose x exceeds 2.2. Continuity 0 stays ruled, so no vertex has z between 0.2 and 0.8. The C ABI header is unchanged.

## 2026-11-30 — Loft continuity 2

`cad_op_loft_wires` scales the mid ring by 2 when `continuity` is 2 or more. Two identical 2 mm squares then have a mid-ring x greater than 2.8. Continuity 1 still scales by 1.5, so that x stays under 2.6. The C ABI header is unchanged.

## 2026-11-30 — Revolve end caps

`solid_revolve_profile` caps both ends of a partial turn. A half turn about +Z of the profile `(5, -2), (8, -2), (8, 2), (5, 2)` has a triangle whose three vertices sit at x = 0. A full turn stays an open-ended tube in the angular sense and has no such triangle. The C ABI header is unchanged.

## 2026-11-30 — Sketch trim click

`cad_sketch_trim_curve` shortens a line to the click when a bound point table places that click on the segment. A line from `(0, 0)` to `(10, 0)` clicked at `(6, 0)` stays one line and its end moves to `(6, 0)`. Without the point table the curve is still removed. The C function has no point argument, so the table is bound beside the call. The C ABI header is unchanged.

## 2026-11-30 — Sketch trim arc

`cad_sketch_trim_curve` shortens an arc to the click when the bound points place that click on the minor arc. An arc of radius 1 about `(0, 0)`, from `(1, 0)` to `(0, 1)`, clicked at `(0.5, sqrt(3)/2)` stays one arc and its end moves to that point. A click off the circle still removes the arc. The C ABI header is unchanged.

## 2026-11-30 — Sketch fillet tangents

`cad_sketch_fillet_2d` keeps both tangent points when the lines share a corner. A radius-2 fillet of `(0, 10)-(0, 0)` and `(0, 0)-(10, 0)` leaves a point at `(0, 2)` and a point at `(2, 0)`. The second tangent is written into a spare slot and the point count grows by one. Writing both into the shared corner left only `(2, 0)`. The C ABI header is unchanged.

## 2026-11-30 — Sketch fillet center

`cad_sketch_fillet_2d` stores the fillet center as a point and names it from the arc. A radius-2 fillet of `(0, 10)-(0, 0)` and `(0, 0)-(10, 0)` leaves a point at `(2, 2)`, and `center_point_id` is that point's id. The old center id `999002` matched nothing. The C ABI header is unchanged.

## 2026-11-30 — Sketch chamfer tangents

`cad_sketch_chamfer_2d` keeps both setbacks when the lines share a corner. A distance-3 chamfer of `(0, 10)-(0, 0)` and `(0, 0)-(10, 0)` leaves a point at `(0, 3)` and a point at `(3, 0)`. The second setback is written into a spare slot and the point count grows by one. Writing both into the shared corner left it at `(0, 0)`. The C ABI header is unchanged.

## 2026-11-30 — Sketch chamfer line

`cad_sketch_chamfer_2d` adds the segment that joins the two setbacks. A distance-3 chamfer of `(0, 10)-(0, 0)` and `(0, 0)-(10, 0)` grows the line count from 2 to 3 and includes a line from `(0, 3)` to `(3, 0)`. The new line is written into a spare slot. The C ABI header is unchanged.

## 2026-11-30 — Sketch region points

`cad_sketch_extract_regions` measures the bound point table when one is set. A 4 by 6 rectangle reports area 24. With no table bound, a four-line loop still reports the hardcoded 10 by 10 square, area 100. The C function does not receive points, so they are bound beside the call. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain

`cad_sketch_extract_regions` walks each line to the one that starts where it ends. A 4 by 6 rectangle listed as bottom `(0, 0)-(4, 0)`, top `(4, 6)-(0, 6)`, right `(4, 0)-(4, 6)`, left `(0, 6)-(0, 0)` reports area 24. Taking vertices in array order reported area 0. The C ABI header is unchanged.

## 2026-11-30 — Sketch region reverse

`cad_sketch_extract_regions` follows an edge stored backward. A 4 by 6 rectangle whose left edge runs from `(0, 0)` to `(0, 6)` reports area 24. Matching only a line that starts at the previous end stopped early and reported area 12. The C ABI header is unchanged.

## 2026-11-30 — Sketch region loops

`cad_sketch_extract_regions` emits one region per disjoint chain. A 4 by 6 rectangle followed by a separate 2 by 2 square reports two regions, areas 24 and 4. The first chain alone left the square out. The C ABI header is unchanged.

## 2026-11-30 — Sketch region hole

`cad_sketch_extract_regions` marks a loop as a hole when every vertex lies inside another loop. A 2 by 2 square from `(1, 1)` to `(3, 3)` inside a 4 by 6 rectangle has `is_outer` 0, and the rectangle stays area 24. A separate square beside the rectangle stays outer. The C ABI header is unchanged.

## 2026-11-30 — Sketch region island

`cad_sketch_extract_regions` uses nesting depth. An even depth is outer and an odd depth is a hole. A 1 by 1 square from `(1.5, 1.5)` to `(2.5, 2.5)` inside a 2 by 2 hole has `is_outer` 1 and area 1. The hole stays `is_outer` 0 and the rectangle stays area 24. Counting any container as a hole marked the island as a hole too. The C ABI header is unchanged.

## 2026-11-30 — Sketch region circle

`cad_sketch_extract_regions` turns a full-circle arc into a region. An arc of radius 1 whose start and end are the same point, with no lines, is one outer region of area pi. The center is the bound point named by `center_point_id`. Arcs were discarded, so the call reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region circle hole

`cad_sketch_extract_regions` treats a smaller circle as a hole of a larger one. A radius-1 arc and a radius-2 arc with the same center report areas pi and `4 * pi`. The inner circle has `is_outer` 0 and the outer circle has `is_outer` 1. Comparing centers alone left both outer. The C ABI header is unchanged.

## 2026-11-30 — Sketch region circle fit

`cad_sketch_extract_regions` keeps a circle outer when the disk crosses a polygon. A radius-10 circle centered at `(2, 3)` on a 4 by 6 rectangle stays `is_outer` 1. The rectangle fits inside that disk, so the rectangle is the hole and its area stays 24. A radius-0.5 circle at the same center stays a hole. Testing only the center marked the overflowing circle as a hole. The C ABI header is unchanged.

## 2026-11-30 — Sketch region construction

`cad_sketch_extract_regions` ignores a construction circle. A full-circle arc of radius 1 with `is_construction` 1 reports no region. A non-construction circle of radius 1 is still one outer region of area pi. The C ABI header is unchanged.

## 2026-11-30 — Sketch region guide lines

`cad_sketch_extract_regions` ignores construction lines. A 4 by 6 rectangle whose four lines have `is_construction` 1 reports no region. A rectangle with `is_construction` 0 still reports area 24. The C ABI header is unchanged.

## 2026-11-30 — Sketch region closed

`cad_sketch_extract_regions` keeps a line chain only when it returns to its start. A 4 by 6 rectangle whose closing line `(0, 6)-(0, 0)` is construction reports no region. The other three lines were measured as a triangle of area 12. A fully closed rectangle still reports area 24. The C ABI header is unchanged.

## 2026-11-30 — Sketch region circle meet

`cad_sketch_extract_regions` treats an arc as a full circle when its ends occupy the same place. An arc of radius 1 from point id 1 at `(0, 0)` to point id 2 at `(0, 0)` is one outer region of area pi. Matching ids only left that arc out. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain meet

`cad_sketch_extract_regions` closes a line chain when the free end occupies the start's place. A 4 by 6 rectangle whose last line ends at point id 5 at `(0, 0)`, while the first line starts at point id 1 at `(0, 0)`, reports area 24. Matching ids only left that chain open. The C ABI header is unchanged.

## 2026-11-30 — Sketch region corner meet

`cad_sketch_extract_regions` joins the next line when its end occupies the current tip's place. A 4 by 6 rectangle whose bottom ends at point id 2 at `(4, 0)`, while the right side starts at point id 6 at `(4, 0)`, reports area 24. Matching ids only stopped the chain at that corner. The C ABI header is unchanged.

## 2026-11-30 — Sketch region spur

`cad_sketch_extract_regions` keeps a closed chain when an earlier line from the same corner does not close. A spur from `(4, 0)` to `(5, 0)` listed before the right side of a 4 by 6 rectangle no longer takes that corner. The rectangle reports area 24. The first leaving line was followed, so the rectangle disappeared. The C ABI header is unchanged.

## 2026-11-30 — Sketch region largest loop

`cad_sketch_extract_regions` keeps the closed path with the larger area. A shortcut from `(4, 0)` to `(0, 6)` and then back to `(0, 0)`, listed before the right side, closes a triangle of area 12. The 4 by 6 rectangle is also closed, so the region is area 24. The first closed path was kept, so the triangle replaced the rectangle. The C ABI header is unchanged.

## 2026-11-30 — Sketch region faces

`cad_sketch_extract_regions` reports each bounded face. A shortcut from `(4, 0)` to `(0, 6)` splits a 4 by 6 rectangle into two faces, and both report area 12. The outer path of area 24 is the unbounded side of the same edges, so it is not a third region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region junction

`cad_sketch_extract_regions` splits an edge where another line ends in its interior. A line from `(2, 0)` to `(2, 6)` meets the middle of a 4 by 6 rectangle, and the two faces each report area 12. The meeting point was not a vertex, so the rectangle stayed area 24. The C ABI header is unchanged.

## 2026-11-30 — Sketch region crossing

`cad_sketch_extract_regions` splits two lines where they cross. Two diagonals of a 4 by 6 rectangle meet at `(2, 3)`, and the four faces each report area 6. The crossing was not a vertex, so those faces were missing. The C ABI header is unchanged.

## 2026-11-30 — Sketch region diameter

`cad_sketch_extract_regions` splits a circle along a diameter. A radius-1 circle at the origin plus a line from `(0, -1)` to `(0, 1)` reports two faces of area pi/2. The circle was one region of area pi. The C ABI header is unchanged.

## 2026-11-30 — Sketch region quadrants

`cad_sketch_extract_regions` splits a circle along every diameter. A radius-1 circle at the origin with diameters from `(0, -1)` to `(0, 1)` and from `(-1, 0)` to `(1, 0)` reports four faces of area pi/4. The first diameter alone left two faces of area pi/2. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chord

`cad_sketch_extract_regions` splits a circle along a chord that misses the center. A line from `(1, 0)` to `(0, 1)` on a radius-1 circle reports a face of area pi/4 - 1/2 and a face of area 3*pi/4 + 1/2. The chord was ignored, so the circle stayed area pi. The C ABI header is unchanged.

## 2026-11-30 — Sketch region secant

`cad_sketch_extract_regions` splits a circle where a line crosses it, even when the endpoints lie outside. A line from `(-2, 0)` to `(2, 0)` across a radius-1 circle reports two faces of area pi/2. The endpoints were off the circle, so the disk stayed area pi. The C ABI header is unchanged.

## 2026-11-30 — Sketch region offset secant

`cad_sketch_extract_regions` splits a circle on an off-center secant whose ends lie outside. A line from `(-2, 0.5)` to `(2, 0.5)` across a radius-1 circle reports a face of area pi/3 - sqrt(3)/4 and a face of area 2*pi/3 + sqrt(3)/4. The ends were outside and the line missed the center, so the disk stayed area pi. The C ABI header is unchanged.

## 2026-11-30 — Sketch region two chords

`cad_sketch_extract_regions` splits a circle on every non-crossing off-center secant. Lines from `(-2, 0.5)` to `(2, 0.5)` and from `(-2, -0.5)` to `(2, -0.5)` report two faces of area pi/3 - sqrt(3)/4 and one face of area pi/3 + sqrt(3)/2. The first secant was kept, so the second cap stayed inside the larger face. The C ABI header is unchanged.

## 2026-11-30 — Sketch region diameter and chord

`cad_sketch_extract_regions` keeps a chord that sits beside a diameter. A line from `(-2, 0)` to `(2, 0)` and a line from `(-2, 0.5)` to `(2, 0.5)` report faces of area pi/2, pi/6 + sqrt(3)/4, and pi/3 - sqrt(3)/4. The diameter was applied alone, so both halves stayed area pi/2. The C ABI header is unchanged.

## 2026-11-30 — Sketch region both chords

`cad_sketch_extract_regions` cuts each side of a diameter when that side holds one chord. A diameter on `y = 0` plus chords on `y = 0.5` and `y = -0.5` reports two faces of area pi/3 - sqrt(3)/4 and two faces of area pi/6 + sqrt(3)/4. One chord was kept, so the other half stayed area pi/2. The C ABI header is unchanged.

## 2026-11-30 — Sketch region stacked chords

`cad_sketch_extract_regions` cuts a semicircle that holds more than one chord. A diameter on `y = 0` plus chords on `y = 0.5` and `y = sqrt(3)/2` reports faces of area pi/2, pi/6 + sqrt(3)/4, pi/6, and pi/6 - sqrt(3)/4. Two chords on one side left that half at area pi/2. The C ABI header is unchanged.

## 2026-11-30 — Sketch region crossing chord

`cad_sketch_extract_regions` keeps a chord that crosses a diameter. A diameter on `y = 0` and a chord on `x = 0.5` report two faces of area pi/6 - sqrt(3)/8 and two faces of area pi/3 + sqrt(3)/8. The crossing was dropped, so the halves stayed area pi/2. The C ABI header is unchanged.

## 2026-11-30 — Sketch region two crossings

`cad_sketch_extract_regions` keeps every chord that crosses one diameter. A diameter on `y = 0` plus chords on `x = 0.5` and `x = -0.5` reports four faces of area pi/6 - sqrt(3)/8 and two faces of area pi/6 + sqrt(3)/4. One crossing was kept, so the other chord disappeared and the halves stayed area pi/2. The C ABI header is unchanged.

## 2026-11-30 — Sketch region crossing chords

`cad_sketch_extract_regions` keeps both chords when they cross each other. Chords on `x = 0.5` and `y = 0.5` report four faces: area pi/12 + 1/4 - sqrt(3)/4, two of area pi/4 - 1/4, and area 5*pi/12 + 1/4 + sqrt(3)/4. The crossing was dropped, so only the first chord remained. The C ABI header is unchanged.

## 2026-11-30 — Sketch region mixed chords

`cad_sketch_extract_regions` keeps a chord that crosses a diameter when another chord sits beside that diameter. A diameter on `y = 0`, a chord on `y = 0.5`, and a chord on `x = 0.5` report six faces: pi/6 - sqrt(3)/8, pi/3 + sqrt(3)/8, pi/12 + 1/4 - sqrt(3)/4, pi/4 - 1/4, pi/12 - 1/4 + sqrt(3)/8, and pi/12 + 1/4 + sqrt(3)/8. The crossing chord was dropped, so only the three faces beside the diameter remained. The C ABI header is unchanged.

## 2026-11-30 — Sketch region flank chords

`cad_sketch_extract_regions` keeps a chord that crosses a diameter when a chord sits on each side. A diameter on `y = 0`, chords on `y = 0.5` and `y = -0.5`, and a chord on `x = 0.5` report eight faces: two of area pi/12 + 1/4 - sqrt(3)/4, two of area pi/4 - 1/4, two of area pi/12 - 1/4 + sqrt(3)/8, and two of area pi/12 + 1/4 + sqrt(3)/8. The crossing chord was dropped, so only the four faces beside the diameter remained. The C ABI header is unchanged.

## 2026-11-30 — Sketch region arc segment

`cad_sketch_extract_regions` keeps a partial arc closed by its chord. An arc of radius 1 from `(1, 0)` to `(0, 1)` plus that chord reports one face of area pi/4 - 1/2. The arc was skipped, so the chord alone reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region arc sector

`cad_sketch_extract_regions` keeps a partial arc closed by two radii. An arc of radius 1 from `(1, 0)` to `(0, 1)` plus the lines from the center to each end reports one face of area pi/4. The radii were ignored, so the arc reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region arc pie

`cad_sketch_extract_regions` keeps both pieces when a partial arc has its chord and its two radii. An arc of radius 1 from `(1, 0)` to `(0, 1)` with the chord and both radii reports the segment of area pi/4 - 1/2 and the triangle of area 1/2. The three lines already close the triangle, and the arc adds the segment. The C ABI header is unchanged.

## 2026-11-30 — Sketch region long chord

`cad_sketch_extract_regions` keeps a partial arc when a longer line contains its chord. An arc of radius 1 from `(1, 0)` to `(0, 1)` and a line from `(2, -1)` to `(-1, 2)` report one face of area pi/4 - 1/2. The line did not end on the arc, so the chord was missed and no region was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region split chord

`cad_sketch_extract_regions` keeps a partial arc when collinear lines together contain its chord. An arc of radius 1 from `(1, 0)` to `(0, 1)`, a line from `(2, -1)` to `(0.5, 0.5)`, and a line from `(0.5, 0.5)` to `(-1, 2)` report one face of area pi/4 - 1/2. Neither line contained both ends, so no region was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region round triangle

`cad_sketch_extract_regions` keeps three arcs that meet only each other. Arcs of radius 1 on `(0, 0)`, `(1, 0)`, and `(0.5, sqrt(3)/2)`, each centered at one point and ending at the other two, report one face of area 0.5 * (pi - sqrt(3)). The arcs were skipped, so no region was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region lens

`cad_sketch_extract_regions` keeps two arcs that meet only each other. Arcs of radius 1 centered at `(0, 0)` and `(1, 0)`, both running from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, report one face of area 2*pi/3 - sqrt(3)/2. The arcs were skipped, so no region was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region arc loop

`cad_sketch_extract_regions` keeps a line chain closed by one arc. Lines `(0, 0)-(1, 0)`, `(2, 1)-(2, 2)`, `(2, 2)-(0, 2)`, and `(0, 2)-(0, 0)`, plus an arc of radius 1 centered at `(1, 1)` from `(1, 0)` to `(2, 1)`, report one face of area 3 + pi/4. The chain was open and the arc was skipped, so no region was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region two arcs

`cad_sketch_extract_regions` keeps two arcs on one line chain. A 3 by 3 square with quarter arcs of radius 1 from `(0, 1)` to `(1, 0)` and from `(2, 0)` to `(3, 1)` reports one face of area 7 + pi/2. One arc was kept, so two arcs reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region three arcs

`cad_sketch_extract_regions` keeps three arcs on one line chain. A 4 by 4 square with quarter arcs of radius 1 from `(0, 1)` to `(1, 0)`, from `(3, 0)` to `(4, 1)`, and from `(4, 3)` to `(3, 4)` reports one face of area 13 + 3*pi/4. Two arcs were kept, so three arcs reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region four arcs

`cad_sketch_extract_regions` keeps four arcs on one line chain. A 4 by 4 square with quarter arcs of radius 1 at all four corners, from `(0, 1)` to `(1, 0)`, from `(3, 0)` to `(4, 1)`, from `(4, 3)` to `(3, 4)`, and from `(1, 4)` to `(0, 3)`, reports one face of area 12 + pi. Three arcs were kept, so four arcs reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region five arcs

`cad_sketch_extract_regions` keeps five arcs on one line chain. A 4 by 4 square with quarter arcs of radius 1 at all four corners, plus a semicircle of radius 0.5 from `(1.5, 0)` to `(2.5, 0)` centered at `(2, 0)`, reports one face of area 12 + pi + pi/8. A half-turn follows the counterclockwise semicircle, so this arc passes through `(2, -0.5)`. Four arcs were kept, so five arcs reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region six arcs

`cad_sketch_extract_regions` keeps six arcs on one line chain. The same 4 by 4 outline plus a second semicircle of radius 0.5 from `(2.5, 4)` to `(1.5, 4)` centered at `(2, 4)` reports one face of area 12 + pi + pi/4. That half-turn passes through `(2, 4.5)`. Five arcs were kept, so six arcs reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region seven arcs

`cad_sketch_extract_regions` keeps seven arcs on one line chain. The same outline plus a semicircle of radius 0.5 from `(0, 2.5)` to `(0, 1.5)` centered at `(0, 2)` reports one face of area 12 + pi + 3*pi/8. That half-turn passes through `(-0.5, 2)`. Six arcs were kept, so seven arcs reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region eight arcs

`cad_sketch_extract_regions` keeps eight arcs on one line chain. The same outline plus a semicircle of radius 0.5 from `(4, 1.5)` to `(4, 2.5)` centered at `(4, 2)` reports one face of area 12 + pi + pi/2. That half-turn passes through `(4.5, 2)`. Seven arcs were kept, so eight arcs reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region two chains

`cad_sketch_extract_regions` keeps two line chains that do not touch. A 2 by 2 square with a quarter arc from `(1, 0)` to `(2, 1)`, and a copy shifted by 10 in x, reports two faces of area 3 + pi/4. One chain was kept, so the second chain reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region square and lens

`cad_sketch_extract_regions` keeps a rounded square and a lens that share no point. The 2 by 2 square with a quarter arc from `(1, 0)` to `(2, 1)`, plus two radius-1 arcs centered at `(10, 0)` and `(11, 0)`, reports the square face of area 3 + pi/4 and the lens face of area 2*pi/3 - sqrt(3)/2. The lens was counted with the chain, so neither face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region square and Reuleaux

`cad_sketch_extract_regions` keeps a rounded square and a Reuleaux triangle that share no point. The 2 by 2 square with a quarter arc from `(1, 0)` to `(2, 1)`, plus the three radius-1 arcs on `(10, 0)`, `(11, 0)`, and `(10.5, sqrt(3)/2)`, reports the square face of area 3 + pi/4 and the Reuleaux face of area 0.5 * (pi - sqrt(3)). The triangle was counted with the chain, so the triangle was dropped. The C ABI header is unchanged.

## 2026-11-30 — Sketch region two Reuleaux triangles

`cad_sketch_extract_regions` keeps two Reuleaux triangles that share no point. The arcs on `(0, 0)`, `(1, 0)`, and `(0.5, sqrt(3)/2)`, plus the same arcs shifted by 10 in x, report two faces of area 0.5 * (pi - sqrt(3)). One triangle was kept, so the second triangle reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region two lenses

`cad_sketch_extract_regions` keeps two lenses that share no point. The arcs centered at `(0, 0)` and `(1, 0)` from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, plus the same arcs shifted by 10 in x, report two faces of area 2*pi/3 - sqrt(3)/2. One lens was kept, so the second lens reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region lens and Reuleaux

`cad_sketch_extract_regions` keeps a lens and a Reuleaux triangle that share no point. The arcs centered at `(0, 0)` and `(1, 0)` from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, plus the three radius-1 arcs on `(10, 0)`, `(11, 0)`, and `(10.5, sqrt(3)/2)`, report the lens face of area 2*pi/3 - sqrt(3)/2 and the triangle face of area 0.5 * (pi - sqrt(3)). Five free arcs were rejected, so both faces were dropped. The C ABI header is unchanged.

## 2026-11-30 — Sketch region three lenses

`cad_sketch_extract_regions` keeps three lenses that share no point. The arcs centered at `(0, 0)` and `(1, 0)`, plus the same arcs shifted by 10 in x and by 20 in x, report three faces of area 2*pi/3 - sqrt(3)/2. Two lenses were kept, so the third lens reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region three Reuleaux triangles

`cad_sketch_extract_regions` keeps three Reuleaux triangles that share no point. The arcs on `(0, 0)`, `(1, 0)`, and `(0.5, sqrt(3)/2)`, plus the same arcs shifted by 10 in x and by 20 in x, report three faces of area 0.5 * (pi - sqrt(3)). Two triangles were kept, so the third triangle reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain beside a lens

`cad_sketch_extract_regions` keeps a five-arc line chain and a lens that share no point. The 4 by 4 outline with four quarter arcs and a semicircle through `(2, -0.5)` reports area 12 + pi + pi/8, and the lens centered at `(20, 0)` and `(21, 0)` reports area 2*pi/3 - sqrt(3)/2. The lens was counted with the chain, so the chain was dropped. The C ABI header is unchanged.

## 2026-11-30 — Sketch region eight-arc chain beside a lens

`cad_sketch_extract_regions` keeps an eight-arc line chain and a lens that share no point. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)`, `(2, 4.5)`, `(-0.5, 2)`, and `(4.5, 2)` reports area 12 + pi + pi/2, and the lens centered at `(20, 0)` and `(21, 0)` reports area 2*pi/3 - sqrt(3)/2. The lens was counted with the chain, so the chain was dropped. The C ABI header is unchanged.

## 2026-11-30 — Sketch region eight-arc chain beside a Reuleaux triangle

`cad_sketch_extract_regions` keeps an eight-arc line chain and a Reuleaux triangle that share no point. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)`, `(2, 4.5)`, `(-0.5, 2)`, and `(4.5, 2)` reports area 12 + pi + pi/2, and the arcs on `(20, 0)`, `(21, 0)`, and `(20.5, sqrt(3)/2)` report area 0.5 * (pi - sqrt(3)). The triangle was counted with the chain, so the chain was dropped. The C ABI header is unchanged.

## 2026-11-30 — Sketch region eight-arc chain beside two lenses

`cad_sketch_extract_regions` keeps an eight-arc line chain and two lenses that share no point. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)`, `(2, 4.5)`, `(-0.5, 2)`, and `(4.5, 2)` reports area 12 + pi + pi/2. The lenses centered at `(20, 0)` and `(21, 0)`, and at `(30, 0)` and `(31, 0)`, each report area 2*pi/3 - sqrt(3)/2. The second lens was counted with the chain, so the chain was dropped. The C ABI header is unchanged.

## 2026-11-30 — Sketch region eight-arc chain beside three lenses

`cad_sketch_extract_regions` keeps an eight-arc line chain and three lenses that share no point. The 4 by 4 outline with four quarter arcs and semicircles through `(2, -0.5)`, `(2, 4.5)`, `(-0.5, 2)`, and `(4.5, 2)` reports area 12 + pi + pi/2. The lenses centered at `(20, 0)` and `(21, 0)`, at `(30, 0)` and `(31, 0)`, and at `(40, 0)` and `(41, 0)` each report area 2*pi/3 - sqrt(3)/2. The third lens was counted with the chain, so the chain was dropped. The C ABI header is unchanged.

## 2026-11-30 — Sketch region four lenses

`cad_sketch_extract_regions` keeps four lenses that share no point. The arcs centered at `(0, 0)` and `(1, 0)`, plus the same arcs shifted by 10, by 20, and by 30 in x, report four faces of area 2*pi/3 - sqrt(3)/2. Three lenses were kept, so the fourth lens reported no region. The C ABI header is unchanged.

## 2026-11-30 — Sketch region lenses that share an endpoint

`cad_sketch_extract_regions` keeps two lenses that share one endpoint. The arcs centered at `(0, 0)` and `(1, 0)`, from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, plus the arcs centered at `(0, sqrt(3))` and `(1, sqrt(3))`, from `(0.5, sqrt(3)/2)` to `(0.5, 3*sqrt(3)/2)`, report two faces of area 2*pi/3 - sqrt(3)/2. The shared endpoint put both lenses in one group, so neither face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of three lenses

`cad_sketch_extract_regions` keeps a chain of three lenses. The arcs centered at `(0, 0)` and `(1, 0)`, from `(0.5, sqrt(3)/2)` to `(0.5, -sqrt(3)/2)`, the arcs centered at `(0, sqrt(3))` and `(1, sqrt(3))`, from `(0.5, sqrt(3)/2)` to `(0.5, 3*sqrt(3)/2)`, and the arcs centered at `(0, 2*sqrt(3))` and `(1, 2*sqrt(3))`, from `(0.5, 3*sqrt(3)/2)` to `(0.5, 5*sqrt(3)/2)`, report three faces of area 2*pi/3 - sqrt(3)/2. The third lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of four lenses

`cad_sketch_extract_regions` keeps a chain of four lenses. The chain of three, plus the arcs centered at `(0, 3*sqrt(3))` and `(1, 3*sqrt(3))`, from `(0.5, 5*sqrt(3)/2)` to `(0.5, 7*sqrt(3)/2)`, reports four faces of area 2*pi/3 - sqrt(3)/2. The fourth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of five lenses

`cad_sketch_extract_regions` keeps a chain of five lenses. The chain of four, plus the arcs centered at `(0, 4*sqrt(3))` and `(1, 4*sqrt(3))`, from `(0.5, 7*sqrt(3)/2)` to `(0.5, 9*sqrt(3)/2)`, reports five faces of area 2*pi/3 - sqrt(3)/2. The fifth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of six lenses

`cad_sketch_extract_regions` keeps a chain of six lenses. The chain of five, plus the arcs centered at `(0, 5*sqrt(3))` and `(1, 5*sqrt(3))`, from `(0.5, 9*sqrt(3)/2)` to `(0.5, 11*sqrt(3)/2)`, reports six faces of area 2*pi/3 - sqrt(3)/2. The sixth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of seven lenses

`cad_sketch_extract_regions` keeps a chain of seven lenses. The chain of six, plus the arcs centered at `(0, 6*sqrt(3))` and `(1, 6*sqrt(3))`, from `(0.5, 11*sqrt(3)/2)` to `(0.5, 13*sqrt(3)/2)`, reports seven faces of area 2*pi/3 - sqrt(3)/2. The seventh lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eight lenses

`cad_sketch_extract_regions` keeps a chain of eight lenses. The chain of seven, plus the arcs centered at `(0, 7*sqrt(3))` and `(1, 7*sqrt(3))`, from `(0.5, 13*sqrt(3)/2)` to `(0.5, 15*sqrt(3)/2)`, reports eight faces of area 2*pi/3 - sqrt(3)/2. The eighth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of nine lenses

`cad_sketch_extract_regions` keeps a chain of nine lenses. The chain of eight, plus the arcs centered at `(0, 8*sqrt(3))` and `(1, 8*sqrt(3))`, from `(0.5, 15*sqrt(3)/2)` to `(0.5, 17*sqrt(3)/2)`, reports nine faces of area 2*pi/3 - sqrt(3)/2. The ninth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of ten lenses

`cad_sketch_extract_regions` keeps a chain of ten lenses. The chain of nine, plus the arcs centered at `(0, 9*sqrt(3))` and `(1, 9*sqrt(3))`, from `(0.5, 17*sqrt(3)/2)` to `(0.5, 19*sqrt(3)/2)`, reports ten faces of area 2*pi/3 - sqrt(3)/2. The tenth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eleven lenses

`cad_sketch_extract_regions` keeps a chain of eleven lenses. The chain of ten, plus the arcs centered at `(0, 10*sqrt(3))` and `(1, 10*sqrt(3))`, from `(0.5, 19*sqrt(3)/2)` to `(0.5, 21*sqrt(3)/2)`, reports eleven faces of area 2*pi/3 - sqrt(3)/2. The eleventh lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of twelve lenses

`cad_sketch_extract_regions` keeps a chain of twelve lenses. The chain of eleven, plus the arcs centered at `(0, 11*sqrt(3))` and `(1, 11*sqrt(3))`, from `(0.5, 21*sqrt(3)/2)` to `(0.5, 23*sqrt(3)/2)`, reports twelve faces of area 2*pi/3 - sqrt(3)/2. The twelfth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of thirteen lenses

`cad_sketch_extract_regions` keeps a chain of thirteen lenses. The chain of twelve, plus the arcs centered at `(0, 12*sqrt(3))` and `(1, 12*sqrt(3))`, from `(0.5, 23*sqrt(3)/2)` to `(0.5, 25*sqrt(3)/2)`, reports thirteen faces of area 2*pi/3 - sqrt(3)/2. The thirteenth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of fourteen lenses

`cad_sketch_extract_regions` keeps a chain of fourteen lenses. The chain of thirteen, plus the arcs centered at `(0, 13*sqrt(3))` and `(1, 13*sqrt(3))`, from `(0.5, 25*sqrt(3)/2)` to `(0.5, 27*sqrt(3)/2)`, reports fourteen faces of area 2*pi/3 - sqrt(3)/2. The fourteenth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of fifteen lenses

`cad_sketch_extract_regions` keeps a chain of fifteen lenses. The chain of fourteen, plus the arcs centered at `(0, 14*sqrt(3))` and `(1, 14*sqrt(3))`, from `(0.5, 27*sqrt(3)/2)` to `(0.5, 29*sqrt(3)/2)`, reports fifteen faces of area 2*pi/3 - sqrt(3)/2. The fifteenth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of sixteen lenses

`cad_sketch_extract_regions` keeps a chain of sixteen lenses. The chain of fifteen, plus the arcs centered at `(0, 15*sqrt(3))` and `(1, 15*sqrt(3))`, from `(0.5, 29*sqrt(3)/2)` to `(0.5, 31*sqrt(3)/2)`, reports sixteen faces of area 2*pi/3 - sqrt(3)/2. The sixteenth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of seventeen lenses

`cad_sketch_extract_regions` keeps a chain of seventeen lenses. The chain of sixteen, plus the arcs centered at `(0, 16*sqrt(3))` and `(1, 16*sqrt(3))`, from `(0.5, 31*sqrt(3)/2)` to `(0.5, 33*sqrt(3)/2)`, reports seventeen faces of area 2*pi/3 - sqrt(3)/2. The seventeenth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eighteen lenses

`cad_sketch_extract_regions` keeps a chain of eighteen lenses. The chain of seventeen, plus the arcs centered at `(0, 17*sqrt(3))` and `(1, 17*sqrt(3))`, from `(0.5, 33*sqrt(3)/2)` to `(0.5, 35*sqrt(3)/2)`, reports eighteen faces of area 2*pi/3 - sqrt(3)/2. The eighteenth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of nineteen lenses

`cad_sketch_extract_regions` keeps a chain of nineteen lenses. The chain of eighteen, plus the arcs centered at `(0, 18*sqrt(3))` and `(1, 18*sqrt(3))`, from `(0.5, 35*sqrt(3)/2)` to `(0.5, 37*sqrt(3)/2)`, reports nineteen faces of area 2*pi/3 - sqrt(3)/2. The nineteenth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of twenty lenses

`cad_sketch_extract_regions` keeps a chain of twenty lenses. The chain of nineteen, plus the arcs centered at `(0, 19*sqrt(3))` and `(1, 19*sqrt(3))`, from `(0.5, 37*sqrt(3)/2)` to `(0.5, 39*sqrt(3)/2)`, reports twenty faces of area 2*pi/3 - sqrt(3)/2. The twentieth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of twenty-one lenses

`cad_sketch_extract_regions` keeps a chain of twenty-one lenses. The chain of twenty, plus the arcs centered at `(0, 20*sqrt(3))` and `(1, 20*sqrt(3))`, from `(0.5, 39*sqrt(3)/2)` to `(0.5, 41*sqrt(3)/2)`, reports twenty-one faces of area 2*pi/3 - sqrt(3)/2. The twenty-first lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of twenty-two lenses

`cad_sketch_extract_regions` keeps a chain of twenty-two lenses. The chain of twenty-one, plus the arcs centered at `(0, 21*sqrt(3))` and `(1, 21*sqrt(3))`, from `(0.5, 41*sqrt(3)/2)` to `(0.5, 43*sqrt(3)/2)`, reports twenty-two faces of area 2*pi/3 - sqrt(3)/2. The twenty-second lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of twenty-three lenses

`cad_sketch_extract_regions` keeps a chain of twenty-three lenses. The chain of twenty-two, plus the arcs centered at `(0, 22*sqrt(3))` and `(1, 22*sqrt(3))`, from `(0.5, 43*sqrt(3)/2)` to `(0.5, 45*sqrt(3)/2)`, reports twenty-three faces of area 2*pi/3 - sqrt(3)/2. The twenty-third lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of twenty-four lenses

`cad_sketch_extract_regions` keeps a chain of twenty-four lenses. The chain of twenty-three, plus the arcs centered at `(0, 23*sqrt(3))` and `(1, 23*sqrt(3))`, from `(0.5, 45*sqrt(3)/2)` to `(0.5, 47*sqrt(3)/2)`, reports twenty-four faces of area 2*pi/3 - sqrt(3)/2. The twenty-fourth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of twenty-five lenses

`cad_sketch_extract_regions` keeps a chain of twenty-five lenses. The chain of twenty-four, plus the arcs centered at `(0, 24*sqrt(3))` and `(1, 24*sqrt(3))`, from `(0.5, 47*sqrt(3)/2)` to `(0.5, 49*sqrt(3)/2)`, reports twenty-five faces of area 2*pi/3 - sqrt(3)/2. The twenty-fifth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of twenty-six lenses

`cad_sketch_extract_regions` keeps a chain of twenty-six lenses. The chain of twenty-five, plus the arcs centered at `(0, 25*sqrt(3))` and `(1, 25*sqrt(3))`, from `(0.5, 49*sqrt(3)/2)` to `(0.5, 51*sqrt(3)/2)`, reports twenty-six faces of area 2*pi/3 - sqrt(3)/2. The twenty-sixth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of twenty-seven lenses

`cad_sketch_extract_regions` keeps a chain of twenty-seven lenses. The chain of twenty-six, plus the arcs centered at `(0, 26*sqrt(3))` and `(1, 26*sqrt(3))`, from `(0.5, 51*sqrt(3)/2)` to `(0.5, 53*sqrt(3)/2)`, reports twenty-seven faces of area 2*pi/3 - sqrt(3)/2. The twenty-seventh lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of twenty-eight lenses

`cad_sketch_extract_regions` keeps a chain of twenty-eight lenses. The chain of twenty-seven, plus the arcs centered at `(0, 27*sqrt(3))` and `(1, 27*sqrt(3))`, from `(0.5, 53*sqrt(3)/2)` to `(0.5, 55*sqrt(3)/2)`, reports twenty-eight faces of area 2*pi/3 - sqrt(3)/2. The twenty-eighth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of twenty-nine lenses

`cad_sketch_extract_regions` keeps a chain of twenty-nine lenses. The chain of twenty-eight, plus the arcs centered at `(0, 28*sqrt(3))` and `(1, 28*sqrt(3))`, from `(0.5, 55*sqrt(3)/2)` to `(0.5, 57*sqrt(3)/2)`, reports twenty-nine faces of area 2*pi/3 - sqrt(3)/2. The twenty-ninth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of thirty lenses

`cad_sketch_extract_regions` keeps a chain of thirty lenses. The chain of twenty-nine, plus the arcs centered at `(0, 29*sqrt(3))` and `(1, 29*sqrt(3))`, from `(0.5, 57*sqrt(3)/2)` to `(0.5, 59*sqrt(3)/2)`, reports thirty faces of area 2*pi/3 - sqrt(3)/2. The thirtieth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of thirty-one lenses

`cad_sketch_extract_regions` keeps a chain of thirty-one lenses. The chain of thirty, plus the arcs centered at `(0, 30*sqrt(3))` and `(1, 30*sqrt(3))`, from `(0.5, 59*sqrt(3)/2)` to `(0.5, 61*sqrt(3)/2)`, reports thirty-one faces of area 2*pi/3 - sqrt(3)/2. The thirty-first lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of thirty-two lenses

`cad_sketch_extract_regions` keeps a chain of thirty-two lenses. The chain of thirty-one, plus the arcs centered at `(0, 31*sqrt(3))` and `(1, 31*sqrt(3))`, from `(0.5, 61*sqrt(3)/2)` to `(0.5, 63*sqrt(3)/2)`, reports thirty-two faces of area 2*pi/3 - sqrt(3)/2. The thirty-second lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of thirty-three lenses

`cad_sketch_extract_regions` keeps a chain of thirty-three lenses. The chain of thirty-two, plus the arcs centered at `(0, 32*sqrt(3))` and `(1, 32*sqrt(3))`, from `(0.5, 63*sqrt(3)/2)` to `(0.5, 65*sqrt(3)/2)`, reports thirty-three faces of area 2*pi/3 - sqrt(3)/2. The thirty-third lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of thirty-four lenses

`cad_sketch_extract_regions` keeps a chain of thirty-four lenses. The chain of thirty-three, plus the arcs centered at `(0, 33*sqrt(3))` and `(1, 33*sqrt(3))`, from `(0.5, 65*sqrt(3)/2)` to `(0.5, 67*sqrt(3)/2)`, reports thirty-four faces of area 2*pi/3 - sqrt(3)/2. The thirty-fourth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of thirty-five lenses

`cad_sketch_extract_regions` keeps a chain of thirty-five lenses. The chain of thirty-four, plus the arcs centered at `(0, 34*sqrt(3))` and `(1, 34*sqrt(3))`, from `(0.5, 67*sqrt(3)/2)` to `(0.5, 69*sqrt(3)/2)`, reports thirty-five faces of area 2*pi/3 - sqrt(3)/2. The thirty-fifth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of thirty-six lenses

`cad_sketch_extract_regions` keeps a chain of thirty-six lenses. The chain of thirty-five, plus the arcs centered at `(0, 35*sqrt(3))` and `(1, 35*sqrt(3))`, from `(0.5, 69*sqrt(3)/2)` to `(0.5, 71*sqrt(3)/2)`, reports thirty-six faces of area 2*pi/3 - sqrt(3)/2. The thirty-sixth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of thirty-seven lenses

`cad_sketch_extract_regions` keeps a chain of thirty-seven lenses. The chain of thirty-six, plus the arcs centered at `(0, 36*sqrt(3))` and `(1, 36*sqrt(3))`, from `(0.5, 71*sqrt(3)/2)` to `(0.5, 73*sqrt(3)/2)`, reports thirty-seven faces of area 2*pi/3 - sqrt(3)/2. The thirty-seventh lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of thirty-eight lenses

`cad_sketch_extract_regions` keeps a chain of thirty-eight lenses. The chain of thirty-seven, plus the arcs centered at `(0, 37*sqrt(3))` and `(1, 37*sqrt(3))`, from `(0.5, 73*sqrt(3)/2)` to `(0.5, 75*sqrt(3)/2)`, reports thirty-eight faces of area 2*pi/3 - sqrt(3)/2. The thirty-eighth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of thirty-nine lenses

`cad_sketch_extract_regions` keeps a chain of thirty-nine lenses. The chain of thirty-eight, plus the arcs centered at `(0, 38*sqrt(3))` and `(1, 38*sqrt(3))`, from `(0.5, 75*sqrt(3)/2)` to `(0.5, 77*sqrt(3)/2)`, reports thirty-nine faces of area 2*pi/3 - sqrt(3)/2. The thirty-ninth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of forty lenses

`cad_sketch_extract_regions` keeps a chain of forty lenses. The chain of thirty-nine, plus the arcs centered at `(0, 39*sqrt(3))` and `(1, 39*sqrt(3))`, from `(0.5, 77*sqrt(3)/2)` to `(0.5, 79*sqrt(3)/2)`, reports forty faces of area 2*pi/3 - sqrt(3)/2. The fortieth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of forty-one lenses

`cad_sketch_extract_regions` keeps a chain of forty-one lenses. The chain of forty, plus the arcs centered at `(0, 40*sqrt(3))` and `(1, 40*sqrt(3))`, from `(0.5, 79*sqrt(3)/2)` to `(0.5, 81*sqrt(3)/2)`, reports forty-one faces of area 2*pi/3 - sqrt(3)/2. The forty-first lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of forty-two lenses

`cad_sketch_extract_regions` keeps a chain of forty-two lenses. The chain of forty-one, plus the arcs centered at `(0, 41*sqrt(3))` and `(1, 41*sqrt(3))`, from `(0.5, 81*sqrt(3)/2)` to `(0.5, 83*sqrt(3)/2)`, reports forty-two faces of area 2*pi/3 - sqrt(3)/2. The forty-second lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of forty-three lenses

`cad_sketch_extract_regions` keeps a chain of forty-three lenses. The chain of forty-two, plus the arcs centered at `(0, 42*sqrt(3))` and `(1, 42*sqrt(3))`, from `(0.5, 83*sqrt(3)/2)` to `(0.5, 85*sqrt(3)/2)`, reports forty-three faces of area 2*pi/3 - sqrt(3)/2. The forty-third lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of forty-four lenses

`cad_sketch_extract_regions` keeps a chain of forty-four lenses. The chain of forty-three, plus the arcs centered at `(0, 43*sqrt(3))` and `(1, 43*sqrt(3))`, from `(0.5, 85*sqrt(3)/2)` to `(0.5, 87*sqrt(3)/2)`, reports forty-four faces of area 2*pi/3 - sqrt(3)/2. The forty-fourth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of forty-five lenses

`cad_sketch_extract_regions` keeps a chain of forty-five lenses. The chain of forty-four, plus the arcs centered at `(0, 44*sqrt(3))` and `(1, 44*sqrt(3))`, from `(0.5, 87*sqrt(3)/2)` to `(0.5, 89*sqrt(3)/2)`, reports forty-five faces of area 2*pi/3 - sqrt(3)/2. The forty-fifth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of forty-six lenses

`cad_sketch_extract_regions` keeps a chain of forty-six lenses. The chain of forty-five, plus the arcs centered at `(0, 45*sqrt(3))` and `(1, 45*sqrt(3))`, from `(0.5, 89*sqrt(3)/2)` to `(0.5, 91*sqrt(3)/2)`, reports forty-six faces of area 2*pi/3 - sqrt(3)/2. The forty-sixth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of forty-seven lenses

`cad_sketch_extract_regions` keeps a chain of forty-seven lenses. The chain of forty-six, plus the arcs centered at `(0, 46*sqrt(3))` and `(1, 46*sqrt(3))`, from `(0.5, 91*sqrt(3)/2)` to `(0.5, 93*sqrt(3)/2)`, reports forty-seven faces of area 2*pi/3 - sqrt(3)/2. The forty-seventh lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of forty-eight lenses

`cad_sketch_extract_regions` keeps a chain of forty-eight lenses. The chain of forty-seven, plus the arcs centered at `(0, 47*sqrt(3))` and `(1, 47*sqrt(3))`, from `(0.5, 93*sqrt(3)/2)` to `(0.5, 95*sqrt(3)/2)`, reports forty-eight faces of area 2*pi/3 - sqrt(3)/2. The forty-eighth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of forty-nine lenses

`cad_sketch_extract_regions` keeps a chain of forty-nine lenses. The chain of forty-eight, plus the arcs centered at `(0, 48*sqrt(3))` and `(1, 48*sqrt(3))`, from `(0.5, 95*sqrt(3)/2)` to `(0.5, 97*sqrt(3)/2)`, reports forty-nine faces of area 2*pi/3 - sqrt(3)/2. The forty-ninth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of fifty lenses

`cad_sketch_extract_regions` keeps a chain of fifty lenses. The chain of forty-nine, plus the arcs centered at `(0, 49*sqrt(3))` and `(1, 49*sqrt(3))`, from `(0.5, 97*sqrt(3)/2)` to `(0.5, 99*sqrt(3)/2)`, reports fifty faces of area 2*pi/3 - sqrt(3)/2. The fiftieth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of fifty-one lenses

`cad_sketch_extract_regions` keeps a chain of fifty-one lenses. The chain of fifty, plus the arcs centered at `(0, 50*sqrt(3))` and `(1, 50*sqrt(3))`, from `(0.5, 99*sqrt(3)/2)` to `(0.5, 101*sqrt(3)/2)`, reports fifty-one faces of area 2*pi/3 - sqrt(3)/2. The fifty-first lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of fifty-two lenses

`cad_sketch_extract_regions` keeps a chain of fifty-two lenses. The chain of fifty-one, plus the arcs centered at `(0, 51*sqrt(3))` and `(1, 51*sqrt(3))`, from `(0.5, 101*sqrt(3)/2)` to `(0.5, 103*sqrt(3)/2)`, reports fifty-two faces of area 2*pi/3 - sqrt(3)/2. The fifty-second lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of fifty-three lenses

`cad_sketch_extract_regions` keeps a chain of fifty-three lenses. The chain of fifty-two, plus the arcs centered at `(0, 52*sqrt(3))` and `(1, 52*sqrt(3))`, from `(0.5, 103*sqrt(3)/2)` to `(0.5, 105*sqrt(3)/2)`, reports fifty-three faces of area 2*pi/3 - sqrt(3)/2. The fifty-third lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of fifty-four lenses

`cad_sketch_extract_regions` keeps a chain of fifty-four lenses. The chain of fifty-three, plus the arcs centered at `(0, 53*sqrt(3))` and `(1, 53*sqrt(3))`, from `(0.5, 105*sqrt(3)/2)` to `(0.5, 107*sqrt(3)/2)`, reports fifty-four faces of area 2*pi/3 - sqrt(3)/2. The fifty-fourth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of fifty-five lenses

`cad_sketch_extract_regions` keeps a chain of fifty-five lenses. The chain of fifty-four, plus the arcs centered at `(0, 54*sqrt(3))` and `(1, 54*sqrt(3))`, from `(0.5, 107*sqrt(3)/2)` to `(0.5, 109*sqrt(3)/2)`, reports fifty-five faces of area 2*pi/3 - sqrt(3)/2. The fifty-fifth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of fifty-six lenses

`cad_sketch_extract_regions` keeps a chain of fifty-six lenses. The chain of fifty-five, plus the arcs centered at `(0, 55*sqrt(3))` and `(1, 55*sqrt(3))`, from `(0.5, 109*sqrt(3)/2)` to `(0.5, 111*sqrt(3)/2)`, reports fifty-six faces of area 2*pi/3 - sqrt(3)/2. The fifty-sixth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of fifty-seven lenses

`cad_sketch_extract_regions` keeps a chain of fifty-seven lenses. The chain of fifty-six, plus the arcs centered at `(0, 56*sqrt(3))` and `(1, 56*sqrt(3))`, from `(0.5, 111*sqrt(3)/2)` to `(0.5, 113*sqrt(3)/2)`, reports fifty-seven faces of area 2*pi/3 - sqrt(3)/2. The fifty-seventh lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of fifty-eight lenses

`cad_sketch_extract_regions` keeps a chain of fifty-eight lenses. The chain of fifty-seven, plus the arcs centered at `(0, 57*sqrt(3))` and `(1, 57*sqrt(3))`, from `(0.5, 113*sqrt(3)/2)` to `(0.5, 115*sqrt(3)/2)`, reports fifty-eight faces of area 2*pi/3 - sqrt(3)/2. The fifty-eighth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of fifty-nine lenses

`cad_sketch_extract_regions` keeps a chain of fifty-nine lenses. The chain of fifty-eight, plus the arcs centered at `(0, 58*sqrt(3))` and `(1, 58*sqrt(3))`, from `(0.5, 115*sqrt(3)/2)` to `(0.5, 117*sqrt(3)/2)`, reports fifty-nine faces of area 2*pi/3 - sqrt(3)/2. The fifty-ninth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of sixty lenses

`cad_sketch_extract_regions` keeps a chain of sixty lenses. The chain of fifty-nine, plus the arcs centered at `(0, 59*sqrt(3))` and `(1, 59*sqrt(3))`, from `(0.5, 117*sqrt(3)/2)` to `(0.5, 119*sqrt(3)/2)`, reports sixty faces of area 2*pi/3 - sqrt(3)/2. The sixtieth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of sixty-one lenses

`cad_sketch_extract_regions` keeps a chain of sixty-one lenses. The chain of sixty, plus the arcs centered at `(0, 60*sqrt(3))` and `(1, 60*sqrt(3))`, from `(0.5, 119*sqrt(3)/2)` to `(0.5, 121*sqrt(3)/2)`, reports sixty-one faces of area 2*pi/3 - sqrt(3)/2. The sixty-first lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of sixty-two lenses

`cad_sketch_extract_regions` keeps a chain of sixty-two lenses. The chain of sixty-one, plus the arcs centered at `(0, 61*sqrt(3))` and `(1, 61*sqrt(3))`, from `(0.5, 121*sqrt(3)/2)` to `(0.5, 123*sqrt(3)/2)`, reports sixty-two faces of area 2*pi/3 - sqrt(3)/2. The sixty-second lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of sixty-three lenses

`cad_sketch_extract_regions` keeps a chain of sixty-three lenses. The chain of sixty-two, plus the arcs centered at `(0, 62*sqrt(3))` and `(1, 62*sqrt(3))`, from `(0.5, 123*sqrt(3)/2)` to `(0.5, 125*sqrt(3)/2)`, reports sixty-three faces of area 2*pi/3 - sqrt(3)/2. The sixty-third lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of sixty-four lenses

`cad_sketch_extract_regions` keeps a chain of sixty-four lenses. The chain of sixty-three, plus the arcs centered at `(0, 63*sqrt(3))` and `(1, 63*sqrt(3))`, from `(0.5, 125*sqrt(3)/2)` to `(0.5, 127*sqrt(3)/2)`, reports sixty-four faces of area 2*pi/3 - sqrt(3)/2. The sixty-fourth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of sixty-five lenses

`cad_sketch_extract_regions` keeps a chain of sixty-five lenses. The chain of sixty-four, plus the arcs centered at `(0, 64*sqrt(3))` and `(1, 64*sqrt(3))`, from `(0.5, 127*sqrt(3)/2)` to `(0.5, 129*sqrt(3)/2)`, reports sixty-five faces of area 2*pi/3 - sqrt(3)/2. The sixty-fifth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of sixty-six lenses

`cad_sketch_extract_regions` keeps a chain of sixty-six lenses. The chain of sixty-five, plus the arcs centered at `(0, 65*sqrt(3))` and `(1, 65*sqrt(3))`, from `(0.5, 129*sqrt(3)/2)` to `(0.5, 131*sqrt(3)/2)`, reports sixty-six faces of area 2*pi/3 - sqrt(3)/2. The sixty-sixth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of sixty-seven lenses

`cad_sketch_extract_regions` keeps a chain of sixty-seven lenses. The chain of sixty-six, plus the arcs centered at `(0, 66*sqrt(3))` and `(1, 66*sqrt(3))`, from `(0.5, 131*sqrt(3)/2)` to `(0.5, 133*sqrt(3)/2)`, reports sixty-seven faces of area 2*pi/3 - sqrt(3)/2. The sixty-seventh lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of sixty-eight lenses

`cad_sketch_extract_regions` keeps a chain of sixty-eight lenses. The chain of sixty-seven, plus the arcs centered at `(0, 67*sqrt(3))` and `(1, 67*sqrt(3))`, from `(0.5, 133*sqrt(3)/2)` to `(0.5, 135*sqrt(3)/2)`, reports sixty-eight faces of area 2*pi/3 - sqrt(3)/2. The sixty-eighth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of sixty-nine lenses

`cad_sketch_extract_regions` keeps a chain of sixty-nine lenses. The chain of sixty-eight, plus the arcs centered at `(0, 68*sqrt(3))` and `(1, 68*sqrt(3))`, from `(0.5, 135*sqrt(3)/2)` to `(0.5, 137*sqrt(3)/2)`, reports sixty-nine faces of area 2*pi/3 - sqrt(3)/2. The sixty-ninth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of seventy lenses

`cad_sketch_extract_regions` keeps a chain of seventy lenses. The chain of sixty-nine, plus the arcs centered at `(0, 69*sqrt(3))` and `(1, 69*sqrt(3))`, from `(0.5, 137*sqrt(3)/2)` to `(0.5, 139*sqrt(3)/2)`, reports seventy faces of area 2*pi/3 - sqrt(3)/2. The seventieth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of seventy-one lenses

`cad_sketch_extract_regions` keeps a chain of seventy-one lenses. The chain of seventy, plus the arcs centered at `(0, 70*sqrt(3))` and `(1, 70*sqrt(3))`, from `(0.5, 139*sqrt(3)/2)` to `(0.5, 141*sqrt(3)/2)`, reports seventy-one faces of area 2*pi/3 - sqrt(3)/2. The seventy-first lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of seventy-two lenses

`cad_sketch_extract_regions` keeps a chain of seventy-two lenses. The chain of seventy-one, plus the arcs centered at `(0, 71*sqrt(3))` and `(1, 71*sqrt(3))`, from `(0.5, 141*sqrt(3)/2)` to `(0.5, 143*sqrt(3)/2)`, reports seventy-two faces of area 2*pi/3 - sqrt(3)/2. The seventy-second lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of seventy-three lenses

`cad_sketch_extract_regions` keeps a chain of seventy-three lenses. The chain of seventy-two, plus the arcs centered at `(0, 72*sqrt(3))` and `(1, 72*sqrt(3))`, from `(0.5, 143*sqrt(3)/2)` to `(0.5, 145*sqrt(3)/2)`, reports seventy-three faces of area 2*pi/3 - sqrt(3)/2. The seventy-third lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of seventy-four lenses

`cad_sketch_extract_regions` keeps a chain of seventy-four lenses. The chain of seventy-three, plus the arcs centered at `(0, 73*sqrt(3))` and `(1, 73*sqrt(3))`, from `(0.5, 145*sqrt(3)/2)` to `(0.5, 147*sqrt(3)/2)`, reports seventy-four faces of area 2*pi/3 - sqrt(3)/2. The seventy-fourth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of seventy-five lenses

`cad_sketch_extract_regions` keeps a chain of seventy-five lenses. The chain of seventy-four, plus the arcs centered at `(0, 74*sqrt(3))` and `(1, 74*sqrt(3))`, from `(0.5, 147*sqrt(3)/2)` to `(0.5, 149*sqrt(3)/2)`, reports seventy-five faces of area 2*pi/3 - sqrt(3)/2. The seventy-fifth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of seventy-six lenses

`cad_sketch_extract_regions` keeps a chain of seventy-six lenses. The chain of seventy-five, plus the arcs centered at `(0, 75*sqrt(3))` and `(1, 75*sqrt(3))`, from `(0.5, 149*sqrt(3)/2)` to `(0.5, 151*sqrt(3)/2)`, reports seventy-six faces of area 2*pi/3 - sqrt(3)/2. The seventy-sixth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of seventy-seven lenses

`cad_sketch_extract_regions` keeps a chain of seventy-seven lenses. The chain of seventy-six, plus the arcs centered at `(0, 76*sqrt(3))` and `(1, 76*sqrt(3))`, from `(0.5, 151*sqrt(3)/2)` to `(0.5, 153*sqrt(3)/2)`, reports seventy-seven faces of area 2*pi/3 - sqrt(3)/2. The seventy-seventh lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of seventy-eight lenses

`cad_sketch_extract_regions` keeps a chain of seventy-eight lenses. The chain of seventy-seven, plus the arcs centered at `(0, 77*sqrt(3))` and `(1, 77*sqrt(3))`, from `(0.5, 153*sqrt(3)/2)` to `(0.5, 155*sqrt(3)/2)`, reports seventy-eight faces of area 2*pi/3 - sqrt(3)/2. The seventy-eighth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of seventy-nine lenses

`cad_sketch_extract_regions` keeps a chain of seventy-nine lenses. The chain of seventy-eight, plus the arcs centered at `(0, 78*sqrt(3))` and `(1, 78*sqrt(3))`, from `(0.5, 155*sqrt(3)/2)` to `(0.5, 157*sqrt(3)/2)`, reports seventy-nine faces of area 2*pi/3 - sqrt(3)/2. The seventy-ninth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eighty lenses

`cad_sketch_extract_regions` keeps a chain of eighty lenses. The chain of seventy-nine, plus the arcs centered at `(0, 79*sqrt(3))` and `(1, 79*sqrt(3))`, from `(0.5, 157*sqrt(3)/2)` to `(0.5, 159*sqrt(3)/2)`, reports eighty faces of area 2*pi/3 - sqrt(3)/2. The eightieth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eighty-one lenses

`cad_sketch_extract_regions` keeps a chain of eighty-one lenses. The chain of eighty, plus the arcs centered at `(0, 80*sqrt(3))` and `(1, 80*sqrt(3))`, from `(0.5, 159*sqrt(3)/2)` to `(0.5, 161*sqrt(3)/2)`, reports eighty-one faces of area 2*pi/3 - sqrt(3)/2. The eighty-first lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eighty-two lenses

`cad_sketch_extract_regions` keeps a chain of eighty-two lenses. The chain of eighty-one, plus the arcs centered at `(0, 81*sqrt(3))` and `(1, 81*sqrt(3))`, from `(0.5, 161*sqrt(3)/2)` to `(0.5, 163*sqrt(3)/2)`, reports eighty-two faces of area 2*pi/3 - sqrt(3)/2. The eighty-second lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eighty-three lenses

`cad_sketch_extract_regions` keeps a chain of eighty-three lenses. The chain of eighty-two, plus the arcs centered at `(0, 82*sqrt(3))` and `(1, 82*sqrt(3))`, from `(0.5, 163*sqrt(3)/2)` to `(0.5, 165*sqrt(3)/2)`, reports eighty-three faces of area 2*pi/3 - sqrt(3)/2. The eighty-third lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eighty-four lenses

`cad_sketch_extract_regions` keeps a chain of eighty-four lenses. The chain of eighty-three, plus the arcs centered at `(0, 83*sqrt(3))` and `(1, 83*sqrt(3))`, from `(0.5, 165*sqrt(3)/2)` to `(0.5, 167*sqrt(3)/2)`, reports eighty-four faces of area 2*pi/3 - sqrt(3)/2. The eighty-fourth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eighty-five lenses

`cad_sketch_extract_regions` keeps a chain of eighty-five lenses. The chain of eighty-four, plus the arcs centered at `(0, 84*sqrt(3))` and `(1, 84*sqrt(3))`, from `(0.5, 167*sqrt(3)/2)` to `(0.5, 169*sqrt(3)/2)`, reports eighty-five faces of area 2*pi/3 - sqrt(3)/2. The eighty-fifth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eighty-six lenses

`cad_sketch_extract_regions` keeps a chain of eighty-six lenses. The chain of eighty-five, plus the arcs centered at `(0, 85*sqrt(3))` and `(1, 85*sqrt(3))`, from `(0.5, 169*sqrt(3)/2)` to `(0.5, 171*sqrt(3)/2)`, reports eighty-six faces of area 2*pi/3 - sqrt(3)/2. The eighty-sixth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eighty-seven lenses

`cad_sketch_extract_regions` keeps a chain of eighty-seven lenses. The chain of eighty-six, plus the arcs centered at `(0, 86*sqrt(3))` and `(1, 86*sqrt(3))`, from `(0.5, 171*sqrt(3)/2)` to `(0.5, 173*sqrt(3)/2)`, reports eighty-seven faces of area 2*pi/3 - sqrt(3)/2. The eighty-seventh lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eighty-eight lenses

`cad_sketch_extract_regions` keeps a chain of eighty-eight lenses. The chain of eighty-seven, plus the arcs centered at `(0, 87*sqrt(3))` and `(1, 87*sqrt(3))`, from `(0.5, 173*sqrt(3)/2)` to `(0.5, 175*sqrt(3)/2)`, reports eighty-eight faces of area 2*pi/3 - sqrt(3)/2. The eighty-eighth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of eighty-nine lenses

`cad_sketch_extract_regions` keeps a chain of eighty-nine lenses. The chain of eighty-eight, plus the arcs centered at `(0, 88*sqrt(3))` and `(1, 88*sqrt(3))`, from `(0.5, 175*sqrt(3)/2)` to `(0.5, 177*sqrt(3)/2)`, reports eighty-nine faces of area 2*pi/3 - sqrt(3)/2. The eighty-ninth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of ninety lenses

`cad_sketch_extract_regions` keeps a chain of ninety lenses. The chain of eighty-nine, plus the arcs centered at `(0, 89*sqrt(3))` and `(1, 89*sqrt(3))`, from `(0.5, 177*sqrt(3)/2)` to `(0.5, 179*sqrt(3)/2)`, reports ninety faces of area 2*pi/3 - sqrt(3)/2. The ninetieth lens made the shared group too large, so no face was reported. The C ABI header is unchanged.

## 2026-11-30 — Sketch region chain of ninety-one lenses

`cad_sketch_extract_regions` keeps a chain of ninety-one lenses. The chain of ninety, plus the arcs centered at `(0, 90*sqrt(3))` and `(1, 90*sqrt(3))`, from `(0.5, 179*sqrt(3)/2)` to `(0.5, 181*sqrt(3)/2)`, reports ninety-one faces of area 2*pi/3 - sqrt(3)/2. The ninety-first lens made the shared group too large, so no face was reported. The C ABI header is unchanged.
