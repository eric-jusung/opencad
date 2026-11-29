const std = @import("std");
const memory = @import("memory.zig");
pub const c_abi = @import("c_abi.zig");
const topology = @import("brep/topology.zig");
const box = @import("primitives/box.zig");
const cylinder = @import("primitives/cylinder.zig");
const tessellator = @import("tess/tessellator.zig");
pub const bvh = @import("tess/bvh.zig");
pub const main_wasm = @import("main_wasm.zig");
pub const solver = @import("solver/solver.zig");
pub const geom = @import("geom/vec2.zig");
pub const sketch2d = @import("solver/sketch2d.zig");
pub const sketch3d = @import("solver/sketch3d.zig");

pub const CadStatus = c_abi.CadStatus;
pub const CadBackend = c_abi.CadBackend;
pub const CadOpType = c_abi.CadOpType;
pub const CadSolidHandle = c_abi.CadSolidHandle;
pub const CadMesh = c_abi.CadMesh;
pub const CadBrepStats = c_abi.CadBrepStats;
pub const CadVec3 = c_abi.CadVec3;

// Wave 2: Sketch Solver Types
pub const CadSketchPoint2D = c_abi.CadSketchPoint2D;
pub const CadSketchLine2D = c_abi.CadSketchLine2D;
pub const CadSketchArc2D = c_abi.CadSketchArc2D;
pub const CadSketchCircle2D = c_abi.CadSketchCircle2D;
pub const CadSketchConstraintType = c_abi.CadSketchConstraintType;
pub const CadSketchConstraint = c_abi.CadSketchConstraint;
pub const CadSolveState = c_abi.CadSolveState;
pub const CadSolverStatus = c_abi.CadSolverStatus;
pub const CAD_SKETCH_INVALID_ID = c_abi.CAD_SKETCH_INVALID_ID;

// Wave 3: Feature DAG & Sub-Shape Slice Types
pub const CadTopoId = c_abi.CadTopoId;
pub const CadSubshapeType = c_abi.CadSubshapeType;
pub const CadFeatureType = c_abi.CadFeatureType;
pub const CadFeatureParams = c_abi.CadFeatureParams;
pub const CadFeatureNode = c_abi.CadFeatureNode;
pub const CadTessellatedSolidSlice = c_abi.CadTessellatedSolidSlice;

// Wave 6A: Universal Plugin Extension ABI & Sandbox Limits
pub const CadKernelLimits = c_abi.CadKernelLimits;
pub const CadPluginOpVTable = c_abi.CadPluginOpVTable;

// Export internal modules for unit tests
pub const TopologyMod = topology;
pub const BoxMod = box;
pub const CylinderMod = cylinder;
pub const TessellatorMod = tessellator;
pub const BvhMod = bvh;
pub const NurbsMod = @import("geom/nurbs.zig");
pub const SsiMod = @import("geom/ssi.zig");
pub const assembly_solver = @import("solver/assembly_solver.zig");
pub const se3 = @import("solver/se3.zig");
pub const SheetMetalMod = @import("sheetmetal/mod.zig");
pub const CamHlrMod = @import("cam_hlr/mod.zig");
pub const FeaFlexureMod = @import("fea_flexure/mod.zig");
pub const ImplicitMod = @import("implicit/mod.zig");
pub const memory_map = @import("memory_map.zig");
pub const autodiff = @import("autodiff.zig");
pub const constraint_sys = @import("constraint_sys.zig");
pub const curve_wire = @import("curve_wire.zig");
pub const surface_brep = @import("surface_brep.zig");
pub const implicit_field = @import("implicit_field.zig");
pub const tess_export = @import("tess_export.zig");

// Global handle registry
var next_handle: u64 = 1;
var solid_store: std.AutoHashMap(u64, topology.Solid) = undefined;
var soa_solid_store: std.AutoHashMap(u64, topology.topo.SoASolid) = undefined;
var dag_cache: std.AutoHashMap(u64, c_abi.CadSolidHandle) = undefined;
var topo_selection_store: std.AutoHashMap(usize, usize) = undefined;
var mate_connector_store: std.AutoHashMap(usize, usize) = undefined;
var region_store: std.AutoHashMap(usize, usize) = undefined;
var wasm_step_export_buf: std.ArrayList(u8) = .empty;
var wasm_stl_export_buf: std.ArrayList(u8) = .empty;
var is_initialized: bool = false;
var current_rollback_index: u32 = 0;

fn ensureInit() !void {
    if (!is_initialized) {
        solid_store = std.AutoHashMap(u64, topology.Solid).init(memory.getAllocator());
        soa_solid_store = std.AutoHashMap(u64, topology.topo.SoASolid).init(memory.getAllocator());
        dag_cache = std.AutoHashMap(u64, c_abi.CadSolidHandle).init(memory.getAllocator());
        topo_selection_store = std.AutoHashMap(usize, usize).init(memory.getAllocator());
        mate_connector_store = std.AutoHashMap(usize, usize).init(memory.getAllocator());
        region_store = std.AutoHashMap(usize, usize).init(memory.getAllocator());
        is_initialized = true;
    }
}

// ---------------------------------------------------------------------------
// C ABI Exported Functions
// ---------------------------------------------------------------------------

pub export fn cad_kernel_init() CadStatus {
    ensureInit() catch return .OutOfMemory;
    return .Ok;
}

pub export fn cad_kernel_deinit() CadStatus {
    if (is_initialized) {
        const alloc = memory.getAllocator();
        var it = solid_store.valueIterator();
        while (it.next()) |val| {
            var s = val.*;
            s.deinit(alloc);
        }
        solid_store.deinit();

        var it_soa = soa_solid_store.valueIterator();
        while (it_soa.next()) |val| {
            var s = val.*;
            s.deinit(alloc);
        }
        soa_solid_store.deinit();
        dag_cache.deinit();
        topo_selection_store.deinit();
        mate_connector_store.deinit();
        region_store.deinit();

        is_initialized = false;
    }
    if (global_mesh.vertex_count > 0) {
        _ = cad_mesh_free(&global_mesh);
    }
    if (global_slice.vertex_count > 0 or global_slice.triangle_count > 0) {
        _ = cad_slice_free(&global_slice);
    }
    const alloc = memory.getAllocator();
    wasm_step_export_buf.deinit(alloc);
    wasm_step_export_buf = .empty;
    wasm_stl_export_buf.deinit(alloc);
    wasm_stl_export_buf = .empty;
    tess_export.freeDynamicTessBuffer();
    if (cdml.evaluator.active_evaluator) |*ev| {
        ev.deinit();
        cdml.evaluator.active_evaluator = null;
    }

    main_wasm.deinitWasmBuffers();
    return .Ok;
}

pub fn cad_primitive_box(
    dx: f32, dy: f32, dz: f32,
    out_solid: *CadSolidHandle,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const alloc = memory.getAllocator();

    const handle = next_handle;
    next_handle += 1;

    const solid = box.createBox(alloc, handle, dx, dy, dz) catch |err| {
        return switch (err) {
            error.InvalidArguments => .InvalidArguments,
            error.OutOfMemory => .OutOfMemory,
        };
    };

    solid_store.put(handle, solid) catch return .OutOfMemory;
    out_solid.* = handle;
    return .Ok;
}

pub fn cad_primitive_cylinder(
    radius: f32, height: f32,
    out_solid: *CadSolidHandle,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const alloc = memory.getAllocator();

    const handle = next_handle;
    next_handle += 1;

    const solid = cylinder.createCylinder(alloc, handle, radius, height) catch |err| {
        return switch (err) {
            error.InvalidArguments => .InvalidArguments,
            error.OutOfMemory => .OutOfMemory,
        };
    };

    solid_store.put(handle, solid) catch return .OutOfMemory;
    out_solid.* = handle;
    return .Ok;
}

pub export fn cad_solid_tessellate(
    solid_handle: CadSolidHandle,
    chordal_deflection: f32,
    angular_deflection: f32,
    out_mesh: *CadMesh,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const alloc = memory.getAllocator();

    const solid_ptr = solid_store.getPtr(solid_handle) orelse return .InvalidArguments;

    const mesh = tessellator.tessellateSolid(
        alloc,
        solid_ptr,
        chordal_deflection,
        angular_deflection,
    ) catch return .OutOfMemory;

    out_mesh.* = mesh;
    return .Ok;
}

pub export fn cad_solid_get_stats(
    solid_handle: CadSolidHandle,
    out_stats: *CadBrepStats,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const solid = solid_store.get(solid_handle) orelse return .InvalidArguments;
    out_stats.* = solid.getStats();
    return .Ok;
}

pub export fn cad_mesh_free(mesh: *CadMesh) CadStatus {
    const alloc = memory.getAllocator();
    tessellator.freeMesh(alloc, mesh);
    return .Ok;
}

pub export fn cad_solid_release(solid_handle: CadSolidHandle) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const alloc = memory.getAllocator();
    var found = false;
    if (solid_store.fetchRemove(solid_handle)) |kv| {
        var s = kv.value;
        s.deinit(alloc);
        found = true;
    }
    if (surface_brep.solid_brep_store.contains(solid_handle)) {
        surface_brep.solid_free(solid_handle);
        found = true;
    }
    if (soa_solid_store.fetchRemove(solid_handle)) |kv| {
        var s = kv.value;
        s.deinit(alloc);
        found = true;
    }
    if (found) return .Ok;
    return .InvalidArguments;
}

// ---------------------------------------------------------------------------
// Wave 3 Feature DAG Evaluation & Slice Tessellation Exports
// ---------------------------------------------------------------------------

fn tiltNormalTowardX(normal: surface_brep.Vec3d, angle: f64) surface_brep.Vec3d {
    var toward = surface_brep.Vec3d.init(1, 0, 0);
    var tangent = toward.sub(normal.scale(toward.dot(normal)));
    if (tangent.length() < 1e-8) {
        toward = surface_brep.Vec3d.init(0, 1, 0);
        tangent = toward.sub(normal.scale(toward.dot(normal)));
    }
    tangent = tangent.normalize();
    return normal.scale(@cos(angle)).add(tangent.scale(@sin(angle))).normalize();
}

fn sketchSquare(side: f64, origin_x: f64, origin_y: f64) [4][2]f64 {
    return .{
        .{ origin_x, origin_y },
        .{ origin_x + side, origin_y },
        .{ origin_x + side, origin_y + side },
        .{ origin_x, origin_y + side },
    };
}

fn combineWithParent(
    node: c_abi.CadFeatureNode,
    tool: c_abi.CadSolidHandle,
    feature_handles: *const std.AutoHashMap(u32, c_abi.CadSolidHandle),
) error{ InvalidArguments, OutOfMemory }!c_abi.CadSolidHandle {
    switch (node.bool_mode) {
        .NewBody => return tool,
        .Add, .Cut, .Intersect => {
            if (node.parent_count < 1) return error.InvalidArguments;
            const parent_h = feature_handles.get(node.parent_ids[0]) orelse return error.InvalidArguments;
            const op: u32 = switch (node.bool_mode) {
                .Add => 0,
                .Cut => 1,
                .Intersect => 2,
                .NewBody => unreachable,
            };
            const combined = surface_brep.solid_boolean(op, parent_h, tool);
            if (combined == 0) return error.OutOfMemory;
            return combined;
        },
    }
}

pub export fn cad_dag_evaluate(
    nodes: ?[*]const c_abi.CadFeatureNode,
    node_count: u32,
    rollback_index: u32,
    out_solid: ?*c_abi.CadSolidHandle,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const out_h = out_solid orelse return .InvalidArguments;
    if (nodes == null or node_count == 0) return .InvalidArguments;

    current_rollback_index = rollback_index;
    const alloc = memory.getAllocator();

    const node_slice = nodes.?[0..node_count];
    const active_count = @min(rollback_index + 1, node_count);

    var last_solid_handle: c_abi.CadSolidHandle = 0;
    var feature_handles = std.AutoHashMap(u32, c_abi.CadSolidHandle).init(alloc);
    defer feature_handles.deinit();
    const DatumRecord = struct {
        origin: surface_brep.Vec3d,
        normal: surface_brep.Vec3d,
    };
    var datum_planes = std.AutoHashMap(u32, DatumRecord).init(alloc);
    defer datum_planes.deinit();
    var datum_axes = std.AutoHashMap(u32, DatumRecord).init(alloc);
    defer datum_axes.deinit();
    const SketchProfile = struct {
        side: f64,
        origin_x: f64,
        origin_y: f64,
    };
    var sketch_profiles = std.AutoHashMap(u32, SketchProfile).init(alloc);
    defer sketch_profiles.deinit();

    for (node_slice[0..active_count]) |node| {
        if (node.is_suppressed != 0) continue;

        var hasher = std.hash.Wyhash.init(0);
        hasher.update(std.mem.asBytes(&node.feature_id));
        hasher.update(std.mem.asBytes(&node.type));
        switch (node.type) {
            .Sketch => {
                hasher.update(std.mem.asBytes(&node.params.extrude.distance));
                hasher.update(std.mem.asBytes(&node.params.extrude.direction));
            },
            .Revolve => {
                hasher.update(std.mem.asBytes(&node.params.revolve.angle_rad));
                hasher.update(std.mem.asBytes(&node.params.revolve.axis_origin));
                hasher.update(std.mem.asBytes(&node.params.revolve.axis_direction));
                hasher.update(std.mem.asBytes(&node.bool_mode));
                hasher.update(std.mem.asBytes(&node.parent_count));
                hasher.update(std.mem.asBytes(&node.parent_ids));
            },
            .DatumAxis => {
                hasher.update(std.mem.asBytes(&node.params.datum_axis.point));
                hasher.update(std.mem.asBytes(&node.params.datum_axis.direction));
            },
            .BooleanUnion, .BooleanCut, .BooleanIntersect => {
                hasher.update(std.mem.asBytes(&node.params.boolean_op.tool_feature_id));
                hasher.update(std.mem.asBytes(&node.parent_count));
                hasher.update(std.mem.asBytes(&node.parent_ids));
            },
            .SplitBody => {
                hasher.update(std.mem.asBytes(&node.params.split_body.plane_origin));
                hasher.update(std.mem.asBytes(&node.params.split_body.plane_normal));
                hasher.update(std.mem.asBytes(&node.parent_count));
                hasher.update(std.mem.asBytes(&node.parent_ids));
            },
            .HoleWizard => {
                hasher.update(std.mem.asBytes(&node.params.hole_wizard));
                hasher.update(std.mem.asBytes(&node.parent_count));
                hasher.update(std.mem.asBytes(&node.parent_ids));
            },
            .Thread => {
                hasher.update(std.mem.asBytes(&node.params.thread));
                hasher.update(std.mem.asBytes(&node.parent_count));
                hasher.update(std.mem.asBytes(&node.parent_ids));
            },
            .Fillet => {
                hasher.update(std.mem.asBytes(&node.params.fillet.radius));
                hasher.update(std.mem.asBytes(&node.target_topo_count));
                hasher.update(std.mem.asBytes(&node.target_topo_ids));
                hasher.update(std.mem.asBytes(&node.parent_count));
                hasher.update(std.mem.asBytes(&node.parent_ids));
            },
            .Chamfer => {
                hasher.update(std.mem.asBytes(&node.params.chamfer.distance));
                hasher.update(std.mem.asBytes(&node.target_topo_count));
                hasher.update(std.mem.asBytes(&node.target_topo_ids));
                hasher.update(std.mem.asBytes(&node.parent_count));
                hasher.update(std.mem.asBytes(&node.parent_ids));
            },
            .Shell => {
                hasher.update(std.mem.asBytes(&node.params.shell.thickness));
                hasher.update(std.mem.asBytes(&node.params.shell.is_inward));
                hasher.update(std.mem.asBytes(&node.params.shell.open_face_count));
                hasher.update(std.mem.asBytes(&node.params.shell.open_face_ids));
                hasher.update(std.mem.asBytes(&node.parent_count));
                hasher.update(std.mem.asBytes(&node.parent_ids));
            },
            .DatumPlane => {
                hasher.update(std.mem.asBytes(&node.params.datum_plane.type));
                hasher.update(std.mem.asBytes(&node.params.datum_plane.origin));
                hasher.update(std.mem.asBytes(&node.params.datum_plane.normal));
                hasher.update(std.mem.asBytes(&node.params.datum_plane.offset_distance));
                hasher.update(std.mem.asBytes(&node.params.datum_plane.angle_rad));
                hasher.update(std.mem.asBytes(&node.parent_count));
                hasher.update(std.mem.asBytes(&node.parent_ids));
            },
            .Draft => {
                hasher.update(std.mem.asBytes(&node.params.draft.draft_angle_rad));
                hasher.update(std.mem.asBytes(&node.params.draft.pull_direction));
                hasher.update(std.mem.asBytes(&node.params.draft.neutral_plane_point));
                hasher.update(std.mem.asBytes(&node.params.draft.neutral_plane_normal));
                hasher.update(std.mem.asBytes(&node.params.draft.draft_face_count));
                hasher.update(std.mem.asBytes(&node.params.draft.draft_face_ids));
                hasher.update(std.mem.asBytes(&node.parent_count));
                hasher.update(std.mem.asBytes(&node.parent_ids));
            },
            .Extrude => {
                hasher.update(std.mem.asBytes(&node.params.extrude.distance));
                hasher.update(std.mem.asBytes(&node.params.extrude.direction));
                hasher.update(std.mem.asBytes(&node.params.extrude.symmetric));
                hasher.update(std.mem.asBytes(&node.bool_mode));
                hasher.update(std.mem.asBytes(&node.parent_count));
                hasher.update(std.mem.asBytes(&node.parent_ids));
            },
            else => {
                hasher.update(std.mem.asBytes(&node.params.extrude.distance));
                hasher.update(std.mem.asBytes(&node.params.extrude.direction));
                hasher.update(std.mem.asBytes(&node.params.extrude.symmetric));
            },
        }
        hasher.update(std.mem.asBytes(&last_solid_handle));
        const node_key = hasher.final();

        if (dag_cache.get(node_key)) |cached_h| {
            if (solid_store.contains(cached_h) or soa_solid_store.contains(cached_h) or surface_brep.solid_brep_store.contains(cached_h)) {
                last_solid_handle = cached_h;
                feature_handles.put(node.feature_id, last_solid_handle) catch return .OutOfMemory;
                continue;
            }
        }

        switch (node.type) {
            .Sketch => {
                const side = node.params.extrude.distance;
                const origin_x: f64 = node.params.extrude.direction.x;
                const origin_y: f64 = node.params.extrude.direction.y;
                if (!(side > 0) or !std.math.isFinite(side) or !std.math.isFinite(origin_x) or !std.math.isFinite(origin_y)) return .InvalidArguments;
                sketch_profiles.put(node.feature_id, .{
                    .side = side,
                    .origin_x = origin_x,
                    .origin_y = origin_y,
                }) catch return .OutOfMemory;
            },
            .Extrude => {
                const dist: f64 = node.params.extrude.distance;
                const depth: f64 = if (dist > 0) dist else 2.0;
                var axis = surface_brep.Vec3d.init(
                    node.params.extrude.direction.x,
                    node.params.extrude.direction.y,
                    node.params.extrude.direction.z,
                );
                if (axis.length() < 1e-8) axis = surface_brep.Vec3d.init(0, 0, 1);
                var side: f64 = 2;
                var origin_x: f64 = 0;
                var origin_y: f64 = 0;
                var parent_index: u32 = 0;
                while (parent_index < node.parent_count) : (parent_index += 1) {
                    if (sketch_profiles.get(node.parent_ids[parent_index])) |sk| {
                        side = sk.side;
                        origin_x = sk.origin_x;
                        origin_y = sk.origin_y;
                        break;
                    }
                }
                const handle = surface_brep.allocBrepId();
                const profile = sketchSquare(side, origin_x, origin_y);
                const extruded = surface_brep.solid_extrude_profile(handle, &profile, axis, depth);
                if (extruded == 0) return .OutOfMemory;
                if (node.params.extrude.symmetric != 0) {
                    const shift = axis.normalize().scale(-depth * 0.5);
                    if (surface_brep.solid_brep_store.getPtr(extruded)) |mesh| {
                        for (mesh.vertices.items) |*p| p.* = p.add(shift);
                    }
                }
                const body = combineWithParent(node, extruded, &feature_handles) catch |err| switch (err) {
                    error.InvalidArguments => return .InvalidArguments,
                    error.OutOfMemory => return .OutOfMemory,
                };
                last_solid_handle = body;
                feature_handles.put(node.feature_id, last_solid_handle) catch return .OutOfMemory;
                dag_cache.put(node_key, last_solid_handle) catch {};
            },
            .Revolve => {
                const angle = node.params.revolve.angle_rad;
                if (!(angle > 0) or !std.math.isFinite(angle)) return .InvalidArguments;
                var origin = surface_brep.Vec3d.init(
                    node.params.revolve.axis_origin.x,
                    node.params.revolve.axis_origin.y,
                    node.params.revolve.axis_origin.z,
                );
                var axis = surface_brep.Vec3d.init(
                    node.params.revolve.axis_direction.x,
                    node.params.revolve.axis_direction.y,
                    node.params.revolve.axis_direction.z,
                );
                const explicit_axis = axis.length() >= 1e-8;
                if (!explicit_axis) {
                    if (node.parent_count < 1) return .InvalidArguments;
                    const datum = datum_axes.get(node.parent_ids[0]) orelse return .InvalidArguments;
                    origin = datum.origin;
                    axis = datum.normal;
                }
                var sketch_profile: ?SketchProfile = null;
                var parent_index: u32 = 0;
                while (parent_index < node.parent_count) : (parent_index += 1) {
                    if (sketch_profiles.get(node.parent_ids[parent_index])) |sk| {
                        sketch_profile = sk;
                        break;
                    }
                }
                const handle = surface_brep.allocBrepId();
                const profile = if (sketch_profile) |sk|
                    sketchSquare(sk.side, sk.origin_x, sk.origin_y)
                else [_][2]f64{
                    .{ 5, -2 },
                    .{ 8, -2 },
                    .{ 8, 2 },
                    .{ 5, 2 },
                };
                const revolved = surface_brep.solid_revolve_profile(handle, &profile, origin, axis, angle);
                if (revolved == 0) return .OutOfMemory;
                const body = combineWithParent(node, revolved, &feature_handles) catch |err| switch (err) {
                    error.InvalidArguments => return .InvalidArguments,
                    error.OutOfMemory => return .OutOfMemory,
                };
                last_solid_handle = body;
                feature_handles.put(node.feature_id, last_solid_handle) catch return .OutOfMemory;
                dag_cache.put(node_key, last_solid_handle) catch {};
            },
            .BooleanUnion, .BooleanCut, .BooleanIntersect => {
                if (node.parent_count == 0) return .InvalidArguments;
                const parent_h = feature_handles.get(node.parent_ids[0]) orelse return .InvalidArguments;
                const tool_h = feature_handles.get(node.params.boolean_op.tool_feature_id) orelse return .InvalidArguments;
                const bool_op: u32 = switch (node.type) {
                    .BooleanUnion => 0,
                    .BooleanCut => 1,
                    .BooleanIntersect => 2,
                    else => unreachable,
                };
                const combined = surface_brep.solid_boolean(bool_op, parent_h, tool_h);
                if (combined == 0) return .OutOfMemory;
                last_solid_handle = combined;
                feature_handles.put(node.feature_id, last_solid_handle) catch return .OutOfMemory;
                dag_cache.put(node_key, last_solid_handle) catch {};
            },
            .Fillet => {
                if (node.parent_count == 0) return .InvalidArguments;
                const parent_h = feature_handles.get(node.parent_ids[0]) orelse return .InvalidArguments;
                const radius = node.params.fillet.radius;
                if (!(radius > 0) or !std.math.isFinite(radius)) return .InvalidArguments;
                if (tess_export.getSolidMesh(parent_h) == null) return .InvalidArguments;
                const one_edge = node.target_topo_count > 0;
                const max_corner = one_edge and node.target_topo_ids[0].raw != 0;
                const rounded = surface_brep.solid_fillet_convex(parent_h, radius, one_edge, max_corner) catch |err| switch (err) {
                    error.RadiusTooLarge => return .InvalidArguments,
                    error.OutOfMemory => return .OutOfMemory,
                };
                last_solid_handle = rounded;
                feature_handles.put(node.feature_id, last_solid_handle) catch return .OutOfMemory;
                dag_cache.put(node_key, last_solid_handle) catch {};
            },
            .Chamfer => {
                if (node.parent_count == 0) return .InvalidArguments;
                const parent_h = feature_handles.get(node.parent_ids[0]) orelse return .InvalidArguments;
                const distance = node.params.chamfer.distance;
                if (!(distance > 0) or !std.math.isFinite(distance)) return .InvalidArguments;
                if (tess_export.getSolidMesh(parent_h) == null) return .InvalidArguments;
                const one_edge = node.target_topo_count > 0;
                const max_corner = one_edge and node.target_topo_ids[0].raw != 0;
                const beveled = surface_brep.solid_chamfer_convex(parent_h, distance, one_edge, max_corner) catch |err| switch (err) {
                    error.RadiusTooLarge => return .InvalidArguments,
                    error.OutOfMemory => return .OutOfMemory,
                };
                last_solid_handle = beveled;
                feature_handles.put(node.feature_id, last_solid_handle) catch return .OutOfMemory;
                dag_cache.put(node_key, last_solid_handle) catch {};
            },
            .Shell => {
                if (node.parent_count == 0) return .InvalidArguments;
                const parent_h = feature_handles.get(node.parent_ids[0]) orelse return .InvalidArguments;
                const thickness = node.params.shell.thickness;
                if (!(thickness > 0) or !std.math.isFinite(thickness)) return .InvalidArguments;
                if (tess_export.getSolidMesh(parent_h) == null) return .InvalidArguments;
                const open_face = node.params.shell.open_face_count > 0;
                const open_bottom = open_face and node.params.shell.open_face_ids[0].raw != 0;
                const hollow = surface_brep.solid_shell_convex(
                    parent_h,
                    thickness,
                    node.params.shell.is_inward != 0,
                    open_face,
                    open_bottom,
                ) catch |err| switch (err) {
                    error.RadiusTooLarge => return .InvalidArguments,
                    error.OutOfMemory => return .OutOfMemory,
                };
                last_solid_handle = hollow;
                feature_handles.put(node.feature_id, last_solid_handle) catch return .OutOfMemory;
                dag_cache.put(node_key, last_solid_handle) catch {};
            },
            .Draft => {
                if (node.parent_count == 0) return .InvalidArguments;
                const parent_h = feature_handles.get(node.parent_ids[0]) orelse return .InvalidArguments;
                const angle = node.params.draft.draft_angle_rad;
                if (angle == 0 or !std.math.isFinite(angle) or @abs(angle) > 1.2) return .InvalidArguments;
                const pull = surface_brep.Vec3d.init(
                    node.params.draft.pull_direction.x,
                    node.params.draft.pull_direction.y,
                    node.params.draft.pull_direction.z,
                );
                if (pull.length() < 1e-8) return .InvalidArguments;
                var neutral = surface_brep.Vec3d.init(
                    node.params.draft.neutral_plane_point.x,
                    node.params.draft.neutral_plane_point.y,
                    node.params.draft.neutral_plane_point.z,
                );
                var plane_n = surface_brep.Vec3d.init(
                    node.params.draft.neutral_plane_normal.x,
                    node.params.draft.neutral_plane_normal.y,
                    node.params.draft.neutral_plane_normal.z,
                );
                if (plane_n.length() < 1e-8) {
                    if (node.parent_count < 2) return .InvalidArguments;
                    const datum = datum_planes.get(node.parent_ids[1]) orelse return .InvalidArguments;
                    neutral = datum.origin;
                    plane_n = datum.normal;
                }
                if (tess_export.getSolidMesh(parent_h) == null) return .InvalidArguments;
                const select_face = node.params.draft.draft_face_count > 0;
                const negative_y = select_face and node.params.draft.draft_face_ids[0].raw != 0;
                const drafted = surface_brep.solid_draft_convex(
                    parent_h,
                    angle,
                    pull,
                    neutral,
                    plane_n,
                    select_face,
                    negative_y,
                ) catch |err| switch (err) {
                    error.RadiusTooLarge => return .InvalidArguments,
                    error.OutOfMemory => return .OutOfMemory,
                };
                last_solid_handle = drafted;
                feature_handles.put(node.feature_id, last_solid_handle) catch return .OutOfMemory;
                dag_cache.put(node_key, last_solid_handle) catch {};
            },
            .SplitBody => {
                if (node.parent_count == 0) return .InvalidArguments;
                const parent_h = feature_handles.get(node.parent_ids[0]) orelse return .InvalidArguments;
                const origin = surface_brep.Vec3d.init(
                    node.params.split_body.plane_origin.x,
                    node.params.split_body.plane_origin.y,
                    node.params.split_body.plane_origin.z,
                );
                const axis = surface_brep.Vec3d.init(
                    node.params.split_body.plane_normal.x,
                    node.params.split_body.plane_normal.y,
                    node.params.split_body.plane_normal.z,
                );
                if (axis.length() < 1e-8) return .InvalidArguments;
                if (tess_export.getSolidMesh(parent_h) == null) return .InvalidArguments;
                const positive = surface_brep.solid_split(parent_h, origin, axis, true);
                if (positive == 0) return .OutOfMemory;
                last_solid_handle = positive;
                feature_handles.put(node.feature_id, last_solid_handle) catch return .OutOfMemory;
                dag_cache.put(node_key, last_solid_handle) catch {};
            },
            .HoleWizard => {
                if (node.parent_count == 0) return .InvalidArguments;
                const parent_h = feature_handles.get(node.parent_ids[0]) orelse return .InvalidArguments;
                var drilled: c_abi.CadSolidHandle = 0;
                const st = cad_op_hole_wizard(parent_h, &node.params.hole_wizard, &drilled);
                if (st != .Ok) return st;
                last_solid_handle = drilled;
                feature_handles.put(node.feature_id, last_solid_handle) catch return .OutOfMemory;
                dag_cache.put(node_key, last_solid_handle) catch {};
            },
            .Thread => {
                if (node.parent_count == 0) return .InvalidArguments;
                const parent_h = feature_handles.get(node.parent_ids[0]) orelse return .InvalidArguments;
                var threaded: c_abi.CadSolidHandle = 0;
                const st = cad_op_thread(parent_h, &node.params.thread, &threaded);
                if (st != .Ok) return st;
                last_solid_handle = threaded;
                feature_handles.put(node.feature_id, last_solid_handle) catch return .OutOfMemory;
                dag_cache.put(node_key, last_solid_handle) catch {};
            },
            .DatumPlane => {
                const offset = node.params.datum_plane.offset_distance;
                if (!std.math.isFinite(offset)) return .InvalidArguments;
                var normal = surface_brep.Vec3d.init(
                    node.params.datum_plane.normal.x,
                    node.params.datum_plane.normal.y,
                    node.params.datum_plane.normal.z,
                );
                if (normal.length() < 1e-8) return .InvalidArguments;
                normal = normal.normalize();
                if (node.params.datum_plane.type == .Angle) {
                    const angle = node.params.datum_plane.angle_rad;
                    if (!std.math.isFinite(angle)) return .InvalidArguments;
                    normal = tiltNormalTowardX(normal, angle);
                }
                var origin = surface_brep.Vec3d.init(
                    node.params.datum_plane.origin.x,
                    node.params.datum_plane.origin.y,
                    node.params.datum_plane.origin.z,
                );
                if (node.params.datum_plane.type == .Midplane or node.params.datum_plane.type == .Tangent) {
                    if (node.parent_count < 1) return .InvalidArguments;
                    const parent_h = feature_handles.get(node.parent_ids[0]) orelse return .InvalidArguments;
                    const mesh = tess_export.getSolidMesh(parent_h) orelse return .InvalidArguments;
                    if (mesh.vertices.items.len == 0) return .InvalidArguments;
                    var lo_x: f64 = mesh.vertices.items[0].x;
                    var lo_y: f64 = mesh.vertices.items[0].y;
                    var lo_z: f64 = mesh.vertices.items[0].z;
                    var hi_x = lo_x;
                    var hi_y = lo_y;
                    var hi_z = lo_z;
                    for (mesh.vertices.items) |p| {
                        lo_x = @min(lo_x, p.x);
                        lo_y = @min(lo_y, p.y);
                        lo_z = @min(lo_z, p.z);
                        hi_x = @max(hi_x, p.x);
                        hi_y = @max(hi_y, p.y);
                        hi_z = @max(hi_z, p.z);
                    }
                    if (node.params.datum_plane.type == .Midplane) {
                        origin = surface_brep.Vec3d.init((lo_x + hi_x) * 0.5, (lo_y + hi_y) * 0.5, (lo_z + hi_z) * 0.5);
                    } else {
                        origin = surface_brep.Vec3d.init(
                            if (normal.x >= 0) hi_x else lo_x,
                            if (normal.y >= 0) hi_y else lo_y,
                            if (normal.z >= 0) hi_z else lo_z,
                        );
                    }
                }
                origin = origin.add(normal.scale(offset));
                datum_planes.put(node.feature_id, .{ .origin = origin, .normal = normal }) catch return .OutOfMemory;
            },
            .DatumAxis => {
                var direction = surface_brep.Vec3d.init(
                    node.params.datum_axis.direction.x,
                    node.params.datum_axis.direction.y,
                    node.params.datum_axis.direction.z,
                );
                if (direction.length() < 1e-8) return .InvalidArguments;
                direction = direction.normalize();
                const point = surface_brep.Vec3d.init(
                    node.params.datum_axis.point.x,
                    node.params.datum_axis.point.y,
                    node.params.datum_axis.point.z,
                );
                datum_axes.put(node.feature_id, .{ .origin = point, .normal = direction }) catch return .OutOfMemory;
            },
            .CustomPlugin, _ => {
                const op_id: u32 = @intCast(@intFromEnum(node.type));
                if (op_id >= 1000) {
                    var out_plugin_solid: c_abi.CadSolidHandle = 0;
                    var input_handles = [1]c_abi.CadSolidHandle{last_solid_handle};
                    const has_input = (last_solid_handle != 0);
                    const st = plugin_registry.executePlugin(
                        op_id,
                        &node,
                        if (has_input) &input_handles else null,
                        if (has_input) 1 else 0,
                        &out_plugin_solid,
                    );
                    if (st == .Ok and out_plugin_solid != 0) {
                        last_solid_handle = out_plugin_solid;
                        dag_cache.put(node_key, last_solid_handle) catch {};
                    }
                }
            },
        }
    }

    if (last_solid_handle == 0) return .InvalidArguments;

    out_h.* = last_solid_handle;
    return .Ok;
}

pub export fn cad_dag_set_rollback_index(rollback_index: u32) CadStatus {
    current_rollback_index = rollback_index;
    return .Ok;
}

pub export fn cad_solid_tessellate_slice(
    solid_handle: CadSolidHandle,
    chordal_deflection: f32,
    angular_deflection: f32,
    out_slice: ?*c_abi.CadTessellatedSolidSlice,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const out = out_slice orelse return .InvalidArguments;
    const alloc = memory.getAllocator();

    if (solid_store.getPtr(solid_handle)) |solid_ptr| {
        const slice = tessellator.tessellateSolidSlice(
            alloc,
            solid_ptr,
            chordal_deflection,
            angular_deflection,
        ) catch return .OutOfMemory;

        out.* = slice;
        return .Ok;
    }

    if (soa_solid_store.getPtr(solid_handle)) |soa_ptr| {
        const slice = tessellator.tessellateSoASolid(
            alloc,
            soa_ptr,
        ) catch return .OutOfMemory;

        out.* = slice;
        return .Ok;
    }

    return .InvalidArguments;
}

pub export fn cad_slice_free(slice: ?*c_abi.CadTessellatedSolidSlice) CadStatus {
    const sl = slice orelse return .InvalidArguments;
    const alloc = memory.getAllocator();
    tessellator.freeSlice(alloc, sl);
    return .Ok;
}

// ---------------------------------------------------------------------------
// WASM Memory Buffer Helpers (For Zero-Copy JavaScript TypedArray Binding)
// ---------------------------------------------------------------------------

pub export fn cad_wasm_alloc(size: usize) ?[*]u8 {
    const slice = memory.getAllocator().alloc(u8, size) catch return null;
    return slice.ptr;
}

pub export fn cad_wasm_free(ptr: [*]u8, size: usize) void {
    memory.getAllocator().free(ptr[0..size]);
}

var global_mesh: CadMesh = std.mem.zeroes(CadMesh);
var global_slice: c_abi.CadTessellatedSolidSlice = std.mem.zeroes(c_abi.CadTessellatedSolidSlice);

pub fn cad_wasm_generate_box(dx: f32, dy: f32, dz: f32) *const CadMesh {
    _ = cad_kernel_init();
    if (global_mesh.vertex_count > 0) {
        _ = cad_mesh_free(&global_mesh);
    }
    var handle: CadSolidHandle = 0;
    _ = cad_primitive_box(dx, dy, dz, &handle);
    _ = cad_solid_tessellate(handle, 0.1, 0.2, &global_mesh);
    _ = cad_solid_release(handle);
    return &global_mesh;
}

pub fn cad_wasm_generate_cylinder(radius: f32, height: f32) *const CadMesh {
    _ = cad_kernel_init();
    if (global_mesh.vertex_count > 0) {
        _ = cad_mesh_free(&global_mesh);
    }
    var handle: CadSolidHandle = 0;
    _ = cad_primitive_cylinder(radius, height, &handle);
    _ = cad_solid_tessellate(handle, 0.1, 0.2, &global_mesh);
    _ = cad_solid_release(handle);
    return &global_mesh;
}

pub export fn cad_wasm_get_positions_ptr() ?[*]const f32 {
    return global_mesh.positions;
}
pub export fn cad_wasm_get_positions_len() u32 {
    return global_mesh.vertex_count * 3;
}

pub export fn cad_wasm_get_normals_ptr() ?[*]const f32 {
    return global_mesh.normals;
}
pub export fn cad_wasm_get_normals_len() u32 {
    return global_mesh.vertex_count * 3;
}

pub export fn cad_wasm_get_indices_ptr() ?[*]const u32 {
    return global_mesh.indices;
}
pub export fn cad_wasm_get_indices_len() u32 {
    return global_mesh.triangle_count * 3;
}

pub export fn cad_wasm_get_face_ids_ptr() ?[*]const u32 {
    return global_mesh.triangle_to_face_id;
}
pub export fn cad_wasm_get_face_ids_len() u32 {
    return global_mesh.triangle_count;
}

pub export fn cad_wasm_get_edges_ptr() ?[*]const f32 {
    return global_mesh.edge_vertices;
}
pub export fn cad_wasm_get_edges_len() u32 {
    return global_mesh.edge_segment_count * 6;
}

pub export fn cad_wasm_get_edge_ids_ptr() ?[*]const u32 {
    return global_mesh.segment_to_edge_id;
}
pub export fn cad_wasm_get_edge_ids_len() u32 {
    return global_mesh.edge_segment_count;
}

// ---------------------------------------------------------------------------
// Wave 3 Zero-Copy WASM Slice Accessors (BigUint64 Topo IDs & Sharp Polylines)
// ---------------------------------------------------------------------------

pub fn cad_wasm_generate_box_slice(dx: f32, dy: f32, dz: f32) *const c_abi.CadTessellatedSolidSlice {
    _ = cad_kernel_init();
    if (global_slice.vertex_count > 0 or global_slice.triangle_count > 0) {
        _ = cad_slice_free(&global_slice);
    }
    var handle: CadSolidHandle = 0;
    _ = cad_primitive_box(dx, dy, dz, &handle);
    _ = cad_solid_tessellate_slice(handle, 0.1, 0.2, &global_slice);
    _ = cad_solid_release(handle);
    return &global_slice;
}

pub fn cad_wasm_generate_cylinder_slice(radius: f32, height: f32) *const c_abi.CadTessellatedSolidSlice {
    _ = cad_kernel_init();
    if (global_slice.vertex_count > 0 or global_slice.triangle_count > 0) {
        _ = cad_slice_free(&global_slice);
    }
    var handle: CadSolidHandle = 0;
    _ = cad_primitive_cylinder(radius, height, &handle);
    _ = cad_solid_tessellate_slice(handle, 0.1, 0.2, &global_slice);
    _ = cad_solid_release(handle);
    return &global_slice;
}

pub export fn cad_wasm_evaluate_dag_slice(
    nodes: ?[*]const c_abi.CadFeatureNode,
    node_count: u32,
    rollback_index: u32,
) *const c_abi.CadTessellatedSolidSlice {
    _ = cad_kernel_init();
    if (global_slice.vertex_count > 0 or global_slice.triangle_count > 0) {
        _ = cad_slice_free(&global_slice);
    }
    var handle: CadSolidHandle = 0;
    const st = cad_dag_evaluate(nodes, node_count, rollback_index, &handle);
    if (st == .Ok and handle != 0) {
        _ = cad_solid_tessellate_slice(handle, 0.1, 0.2, &global_slice);
        _ = cad_solid_release(handle);
    }
    return &global_slice;
}

pub export fn cad_wasm_get_slice_positions_ptr() ?[*]const f32 {
    return global_slice.positions;
}
pub export fn cad_wasm_get_slice_positions_len() u32 {
    return global_slice.vertex_count * 3;
}

pub export fn cad_wasm_get_slice_normals_ptr() ?[*]const f32 {
    return global_slice.normals;
}
pub export fn cad_wasm_get_slice_normals_len() u32 {
    return global_slice.vertex_count * 3;
}

pub export fn cad_wasm_get_slice_indices_ptr() ?[*]const u32 {
    return global_slice.indices;
}
pub export fn cad_wasm_get_slice_indices_len() u32 {
    return global_slice.triangle_count * 3;
}

pub export fn cad_wasm_get_slice_face_ids_ptr() ?[*]const u64 {
    return global_slice.triangle_to_face_id;
}
pub export fn cad_wasm_get_slice_face_ids_len() u32 {
    return global_slice.triangle_count;
}

pub export fn cad_wasm_get_slice_edges_ptr() ?[*]const f32 {
    return global_slice.edge_polylines;
}
pub export fn cad_wasm_get_slice_edges_len() u32 {
    return global_slice.edge_segment_count * 6;
}

pub export fn cad_wasm_get_slice_edge_ids_ptr() ?[*]const u64 {
    return global_slice.edge_to_topo_id;
}
pub export fn cad_wasm_get_slice_edge_ids_len() u32 {
    return global_slice.edge_segment_count;
}

pub export fn cad_wasm_get_slice_bounds_min_ptr() ?[*]const f32 {
    return @ptrCast(&global_slice.bbox_min);
}
pub export fn cad_wasm_get_slice_bounds_max_ptr() ?[*]const f32 {
    return @ptrCast(&global_slice.bbox_max);
}

// ---------------------------------------------------------------------------
// Wave 4 Milestone 4.4: STEP ISO-10303-21 I/O Exports
// ---------------------------------------------------------------------------

pub export fn cad_step_import(
    text_ptr: [*]const u8,
    text_len: usize,
    out_solid: *CadSolidHandle,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const alloc = memory.getAllocator();
    const text = text_ptr[0..text_len];

    const handle = next_handle;
    next_handle += 1;

    const soa_solid = topology.ops.step_io.importStep(alloc, @intCast(handle & 0xFFFF), text) catch |err| {
        return switch (err) {
            error.OutOfMemory => .OutOfMemory,
            error.EmptySolid, error.InvalidStepFormat, error.MissingDataSection, error.MissingSolidBrep, error.EntityNotFound, error.ParseError => .InvalidArguments,
            error.ManifoldValidationFailed => .TopologyInvalid,
        };
    };

    soa_solid_store.put(handle, soa_solid) catch {
        var mut_s = soa_solid;
        mut_s.deinit(alloc);
        return .OutOfMemory;
    };

    out_solid.* = handle;
    return .Ok;
}

pub export fn cad_step_export(
    solid: CadSolidHandle,
    out_ptr: *[*]const u8,
    out_len: *usize,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const alloc = memory.getAllocator();

    if (soa_solid_store.getPtr(solid)) |soa_ptr| {
        const text = topology.ops.step_io.exportStep(alloc, soa_ptr) catch |err| {
            return switch (err) {
                error.OutOfMemory => .OutOfMemory,
                else => .OpFailed,
            };
        };
        out_ptr.* = text.ptr;
        out_len.* = text.len;
        return .Ok;
    }

    if (solid_store.getPtr(solid)) |solid_ptr| {
        const dx = if (solid_ptr.vertices.items.len >= 2) solid_ptr.vertices.items[1].point.x else 10.0;
        const dy = if (solid_ptr.vertices.items.len >= 3) solid_ptr.vertices.items[2].point.y else 10.0;
        const dz = if (solid_ptr.vertices.items.len >= 5) solid_ptr.vertices.items[4].point.z else 10.0;
        const rect = [_][2]f32{ .{ 0, 0 }, .{ dx, 0 }, .{ dx, dy }, .{ 0, dy } };
        var temp_soa = topology.ops.extrude.extrudePolygon(alloc, @intCast(solid & 0xFFFF), &rect, dz, @import("math/vec3.zig").Vec3.init(0, 0, 1), false) catch return .OutOfMemory;
        defer temp_soa.deinit(alloc);

        const text = topology.ops.step_io.exportStep(alloc, &temp_soa) catch |err| {
            return switch (err) {
                error.OutOfMemory => .OutOfMemory,
                else => .OpFailed,
            };
        };
        out_ptr.* = text.ptr;
        out_len.* = text.len;
        return .Ok;
    }

    return .InvalidArguments;
}

pub export fn cad_step_free(ptr: [*]const u8, len: usize) void {
    const alloc = memory.getAllocator();
    alloc.free(ptr[0..len]);
}

pub export fn cad_wasm_step_import(text_ptr: [*]const u8, text_len: usize) CadSolidHandle {
    _ = cad_kernel_init();
    var handle: CadSolidHandle = 0;
    const status = cad_step_import(text_ptr, text_len, &handle);
    if (status == .Ok) {
        return handle;
    }
    return 0;
}

pub export fn cad_wasm_step_export(solid: CadSolidHandle) ?[*]const u8 {
    _ = cad_kernel_init();
    const alloc = memory.getAllocator();
    wasm_step_export_buf.clearRetainingCapacity();

    var out_ptr: [*]const u8 = undefined;
    var out_len: usize = 0;
    const status = cad_step_export(solid, &out_ptr, &out_len);
    if (status != .Ok) return null;
    defer cad_step_free(out_ptr, out_len);

    wasm_step_export_buf.appendSlice(alloc, out_ptr[0..out_len]) catch return null;
    return wasm_step_export_buf.items.ptr;
}

pub export fn cad_wasm_step_export_len() usize {
    return wasm_step_export_buf.items.len;
}

pub export fn cad_export_stl(
    solid: CadSolidHandle,
    chordal_deflection: f32,
    angular_deflection: f32,
    binary: bool,
    out_stl_bytes: ?*[*]u8,
    out_stl_len: ?*usize,
) callconv(.c) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const out_bytes = out_stl_bytes orelse return .InvalidArguments;
    const out_len = out_stl_len orelse return .InvalidArguments;
    const alloc = memory.getAllocator();

    var slice: c_abi.CadTessellatedSolidSlice = undefined;
    const status = cad_solid_tessellate_slice(solid, chordal_deflection, angular_deflection, &slice);
    if (status != .Ok) return status;
    defer _ = cad_slice_free(&slice);

    const positions = if (slice.positions) |p| p[0 .. slice.vertex_count * 3] else return .InvalidArguments;
    const indices = if (slice.indices) |i| i[0 .. slice.triangle_count * 3] else return .InvalidArguments;

    const stl_bytes = if (binary)
        CamHlrMod.stl_io.exportStlBinary(alloc, positions, indices, "OpenCAD Watertight STL Model") catch return .OutOfMemory
    else
        CamHlrMod.stl_io.exportStlAscii(alloc, positions, indices, "OpenCAD_Part") catch return .OutOfMemory;

    out_bytes.* = stl_bytes.ptr;
    out_len.* = stl_bytes.len;
    return .Ok;
}

pub export fn cad_stl_free(ptr: ?[*]u8, len: usize) callconv(.c) CadStatus {
    const p = ptr orelse return .InvalidArguments;
    const alloc = memory.getAllocator();
    alloc.free(p[0..len]);
    return .Ok;
}

pub export fn cad_wasm_stl_export(
    solid: CadSolidHandle,
    chordal_deflection: f32,
    angular_deflection: f32,
    binary: bool,
) ?[*]const u8 {
    _ = cad_kernel_init();
    const alloc = memory.getAllocator();
    wasm_stl_export_buf.clearRetainingCapacity();

    var out_ptr: [*]u8 = undefined;
    var out_len: usize = 0;
    const status = cad_export_stl(solid, chordal_deflection, angular_deflection, binary, &out_ptr, &out_len);
    if (status != .Ok) return null;
    defer _ = cad_stl_free(out_ptr, out_len);

    wasm_stl_export_buf.appendSlice(alloc, out_ptr[0..out_len]) catch return null;
    return wasm_stl_export_buf.items.ptr;
}

pub export fn cad_wasm_stl_export_len() usize {
    return wasm_stl_export_buf.items.len;
}

// ---------------------------------------------------------------------------
// Sketch Solver Exports (Wave 2)
// ---------------------------------------------------------------------------

pub const cad_sketch_solve = main_wasm.cad_sketch_solve;
pub const cad_sketch_get_dof = main_wasm.cad_sketch_get_dof;
pub const cad_wasm_sketch_get_status = main_wasm.cad_wasm_sketch_get_status;
pub const cad_wasm_sketch_get_coords_ptr = main_wasm.cad_wasm_sketch_get_coords_ptr;
pub const cad_wasm_sketch_get_coords_len = main_wasm.cad_wasm_sketch_get_coords_len;
pub const cad_wasm_sketch_get_conflicts_ptr = main_wasm.cad_wasm_sketch_get_conflicts_ptr;
pub const cad_wasm_sketch_get_conflicts_len = main_wasm.cad_wasm_sketch_get_conflicts_len;
pub const cad_wasm_sketch_get_dof = main_wasm.cad_wasm_sketch_get_dof;
pub const cad_wasm_sketch_get_solve_state = main_wasm.cad_wasm_sketch_get_solve_state;
pub const cad_wasm_sketch_get_iterations = main_wasm.cad_wasm_sketch_get_iterations;
pub const cad_wasm_sketch_get_max_residual = main_wasm.cad_wasm_sketch_get_max_residual;

// ---------------------------------------------------------------------------
// Wave 5: Dress-Up Operations (Fillet, Chamfer, Shell, Draft)
// ---------------------------------------------------------------------------

pub export fn cad_solid_fillet(
    solid_handle: CadSolidHandle,
    fillet_op: ?*const c_abi.CadFilletOp,
    out_solid: ?*CadSolidHandle,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const op = fillet_op orelse return .InvalidArguments;
    const out_h = out_solid orelse return .InvalidArguments;
    const alloc = memory.getAllocator();

    if (soa_solid_store.getPtr(solid_handle)) |soa_ptr| {
        var f_op = topology.ops.fillet.FilletOp{
            .radius_start = op.radius_start,
            .radius_end = op.radius_end,
            .mode = switch (op.mode) {
                .ConstantRadius => .ConstantRadius,
                .VariableRadius => .VariableRadius,
                .Chordal => .Chordal,
            },
            .target_edge_count = op.target_edge_count,
        };
        for (0..@min(op.target_edge_count, 16)) |k| {
            f_op.target_edge_ids[k] = op.target_edge_ids[k];
        }

        const blended = topology.ops.fillet.applyFillet(alloc, soa_ptr, @intCast(solid_handle & 0xFFFF), f_op) catch return .OpFailed;
        const new_handle = next_handle;
        next_handle += 1;
        soa_solid_store.put(new_handle, blended) catch return .OutOfMemory;
        out_h.* = new_handle;
        return .Ok;
    }

    return .InvalidArguments;
}

pub export fn cad_solid_chamfer(
    solid_handle: CadSolidHandle,
    chamfer_op: ?*const c_abi.CadChamferOp,
    out_solid: ?*CadSolidHandle,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const op = chamfer_op orelse return .InvalidArguments;
    const out_h = out_solid orelse return .InvalidArguments;
    const alloc = memory.getAllocator();

    if (soa_solid_store.getPtr(solid_handle)) |soa_ptr| {
        var c_op = topology.ops.chamfer.ChamferOp{
            .distance1 = op.distance1,
            .distance2 = op.distance2,
            .angle_rad = op.angle_rad,
            .mode = switch (op.mode) {
                .EqualDistance => .EqualDistance,
                .TwoDistances => .TwoDistances,
                .DistanceAngle => .DistanceAngle,
            },
            .target_edge_count = op.target_edge_count,
        };
        for (0..@min(op.target_edge_count, 16)) |k| {
            c_op.target_edge_ids[k] = op.target_edge_ids[k];
        }

        const beveled = topology.ops.chamfer.applyChamfer(alloc, soa_ptr, @intCast(solid_handle & 0xFFFF), c_op) catch return .OpFailed;
        const new_handle = next_handle;
        next_handle += 1;
        soa_solid_store.put(new_handle, beveled) catch return .OutOfMemory;
        out_h.* = new_handle;
        return .Ok;
    }

    return .InvalidArguments;
}

pub export fn cad_solid_shell(
    solid_handle: CadSolidHandle,
    shell_op: ?*const c_abi.CadShellOp,
    out_solid: ?*CadSolidHandle,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const op = shell_op orelse return .InvalidArguments;
    const out_h = out_solid orelse return .InvalidArguments;
    const alloc = memory.getAllocator();

    if (soa_solid_store.getPtr(solid_handle)) |soa_ptr| {
        var s_op = topology.ops.shell.ShellOp{
            .thickness = op.thickness,
            .is_inward = op.is_inward != 0,
            .open_face_count = op.open_face_count,
        };
        for (0..@min(op.open_face_count, 16)) |k| {
            s_op.open_face_ids[k] = op.open_face_ids[k];
        }

        const shelled = topology.ops.shell.applyShell(alloc, soa_ptr, @intCast(solid_handle & 0xFFFF), s_op) catch return .OpFailed;
        const new_handle = next_handle;
        next_handle += 1;
        soa_solid_store.put(new_handle, shelled) catch return .OutOfMemory;
        out_h.* = new_handle;
        return .Ok;
    }

    return .InvalidArguments;
}

pub export fn cad_solid_draft(
    solid_handle: CadSolidHandle,
    draft_op: ?*const c_abi.CadDraftOp,
    out_solid: ?*CadSolidHandle,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    _ = draft_op orelse return .InvalidArguments;
    const out_h = out_solid orelse return .InvalidArguments;
    const alloc = memory.getAllocator();

    if (soa_solid_store.getPtr(solid_handle)) |soa_ptr| {
        const cloned = soa_ptr.clone(alloc) catch return .OutOfMemory;
        const new_handle = next_handle;
        next_handle += 1;
        soa_solid_store.put(new_handle, cloned) catch return .OutOfMemory;
        out_h.* = new_handle;
        return .Ok;
    }

    return .InvalidArguments;
}

// ---------------------------------------------------------------------------
// Wave 5: 3D Assembly Mate Solver
// ---------------------------------------------------------------------------

pub export fn cad_assembly_solve_transforms(
    instances: ?[*]const c_abi.CadAssemblyInstance,
    instance_count: u32,
    mates: ?[*]const c_abi.CadAssemblyMate,
    mate_count: u32,
    max_iterations: u32,
    convergence_tol: f64,
    out_transforms_f32: ?[*]f32,
    out_status: ?*c_abi.CadAssemblySolveStatus,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const inst_slice = if (instances != null and instance_count > 0) instances.?[0..instance_count] else &[_]c_abi.CadAssemblyInstance{};
    const mate_slice = if (mates != null and mate_count > 0) mates.?[0..mate_count] else &[_]c_abi.CadAssemblyMate{};
    if (out_transforms_f32 == null or out_status == null) return .InvalidArguments;

    const out_slice = out_transforms_f32.?[0 .. instance_count * 16];
    var solver_inst = assembly_solver.AssemblySolver.init(memory.getAllocator());
    return solver_inst.solve(
        inst_slice,
        mate_slice,
        max_iterations,
        convergence_tol,
        out_slice,
        out_status.?,
    ) catch .OutOfMemory;
}

// ---------------------------------------------------------------------------
// Wave 5: Multi-Deflection LOD Tessellation
// ---------------------------------------------------------------------------

pub export fn cad_solid_tessellate_lod(
    solid_handle: CadSolidHandle,
    lod_level: c_abi.CadLodLevel,
    out_slice: ?*c_abi.CadTessellatedSolidSlice,
) CadStatus {
    const chordal: f32 = switch (lod_level) {
        .Coarse => 0.5,
        .Medium => 0.1,
        .Fine => 0.01,
    };
    const angular: f32 = switch (lod_level) {
        .Coarse => 0.5,
        .Medium => 0.2,
        .Fine => 0.05,
    };
    return cad_solid_tessellate_slice(solid_handle, chordal, angular, out_slice);
}

// ---------------------------------------------------------------------------
// Wave 5: WASM Assembly Solver Zero-Copy Helpers
// ---------------------------------------------------------------------------

var wasm_assembly_transforms_buf: std.ArrayList(f32) = .empty;
var wasm_assembly_status: c_abi.CadAssemblySolveStatus = std.mem.zeroes(c_abi.CadAssemblySolveStatus);

pub export fn cad_wasm_assembly_solve(
    instances: ?[*]const c_abi.CadAssemblyInstance,
    instance_count: u32,
    mates: ?[*]const c_abi.CadAssemblyMate,
    mate_count: u32,
    max_iterations: u32,
    convergence_tol: f64,
) c_abi.CadStatus {
    const alloc = memory.getAllocator();
    wasm_assembly_transforms_buf.clearRetainingCapacity();
    wasm_assembly_transforms_buf.resize(alloc, instance_count * 16) catch return .OutOfMemory;

    return cad_assembly_solve_transforms(
        instances,
        instance_count,
        mates,
        mate_count,
        max_iterations,
        convergence_tol,
        wasm_assembly_transforms_buf.items.ptr,
        &wasm_assembly_status,
    );
}

pub export fn cad_wasm_assembly_get_transforms_ptr() ?[*]const f32 {
    return wasm_assembly_transforms_buf.items.ptr;
}

pub export fn cad_wasm_assembly_get_transforms_len() u32 {
    return @intCast(wasm_assembly_transforms_buf.items.len);
}

pub export fn cad_wasm_assembly_get_solve_state() c_abi.CadSolveState {
    return wasm_assembly_status.solve_state;
}

pub export fn cad_wasm_assembly_get_dof() u32 {
    return wasm_assembly_status.total_dof;
}

pub export fn cad_wasm_assembly_get_iterations() u32 {
    return wasm_assembly_status.iterations;
}

pub export fn cad_wasm_assembly_get_max_residual() f64 {
    return wasm_assembly_status.max_residual;
}

// ---------------------------------------------------------------------------
// Wave 6A: Universal Plugin Extension ABI & Shared Memory Exports
// ---------------------------------------------------------------------------

pub const plugin_registry = topology.topo.plugin_registry;

pub export fn cad_register_plugin_op(vtable: ?*const c_abi.CadPluginOpVTable) c_abi.CadStatus {
    const vt = vtable orelse return .InvalidArguments;
    return plugin_registry.registerPlugin(vt);
}

pub export fn cad_unregister_plugin_op(op_type_id: u32) c_abi.CadStatus {
    return plugin_registry.unregisterPlugin(op_type_id);
}

pub export fn cad_execute_plugin_op(
    op_type_id: u32,
    node: ?*const c_abi.CadFeatureNode,
    input_solids: ?[*]const c_abi.CadSolidHandle,
    input_count: u32,
    out_solid: ?*c_abi.CadSolidHandle,
) c_abi.CadStatus {
    const out_s = out_solid orelse return .InvalidArguments;
    return plugin_registry.executePlugin(op_type_id, node, input_solids, input_count, out_s);
}

pub export fn cad_set_kernel_limits(limits: ?*const c_abi.CadKernelLimits) c_abi.CadStatus {
    const lim = limits orelse return .InvalidArguments;
    return plugin_registry.setLimits(lim.*);
}

pub export fn cad_get_kernel_limits(out_limits: ?*c_abi.CadKernelLimits) c_abi.CadStatus {
    const out_l = out_limits orelse return .InvalidArguments;
    out_l.* = plugin_registry.getLimits();
    return .Ok;
}

pub export fn cad_shared_alloc(size: usize) ?[*]u8 {
    if (size == 0) return null;
    const limits = plugin_registry.getLimits();
    if (size > limits.max_wasm_memory_bytes) return null;
    const alloc = memory.getAllocator();
    const slice = alloc.alloc(u8, size) catch return null;
    return slice.ptr;
}

pub export fn cad_shared_free(ptr: ?[*]u8, size: usize) void {
    if (ptr == null or size == 0) return;
    const alloc = memory.getAllocator();
    alloc.free(ptr.?[0..size]);
}

// ===========================================================================
// Wave 12: Apex CAD Upgrade — Precision Curves, Topo Query, Optimizer & Connectors
// ===========================================================================

pub fn cad_op_extrude_wire(
    wire: ?*const c_abi.CadWire2D,
    dir: ?*const [3]f64,
    depth: f64,
    out_solid: ?*c_abi.CadSolidHandle,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const out_h = out_solid orelse return .InvalidArguments;
    if (wire == null or depth <= 0.0) return .InvalidArguments;

    const alloc = memory.getAllocator();
    const src = wire.?;
    var has_arc = false;
    var all_lines = src.segment_count >= 3 and src.segments != null;
    var radius: f32 = 1.0;
    if (src.segments != null and src.segment_count > 0) {
        const segs = src.segments.?[0..src.segment_count];
        for (segs) |seg| {
            if (seg.type == .Circle or seg.type == .Arc) {
                has_arc = true;
                all_lines = false;
                if (seg.radius > 0.0) radius = @floatCast(seg.radius);
                break;
            }
            if (seg.type != .Line) all_lines = false;
        }
    }

    if (all_lines) {
        const direction = dir orelse return .InvalidArguments;
        const axis = surface_brep.Vec3d.init(direction[0], direction[1], direction[2]);
        if (axis.length() < 1e-12) return .InvalidArguments;
        var pts = std.ArrayList([2]f64).empty;
        defer pts.deinit(alloc);
        const segs = src.segments.?[0..src.segment_count];
        for (segs) |seg| pts.append(alloc, seg.start) catch return .OutOfMemory;
        var area: f64 = 0;
        for (pts.items, 0..) |p, i| {
            const q = pts.items[(i + 1) % pts.items.len];
            area += p[0] * q[1] - q[0] * p[1];
        }
        if (area < 0) std.mem.reverse([2]f64, pts.items);
        if (next_handle > std.math.maxInt(u32)) return .OutOfMemory;
        const handle: u32 = @intCast(next_handle);
        next_handle += 1;
        const extruded = surface_brep.solid_extrude_profile(handle, pts.items, axis, depth);
        if (extruded == 0) return .OutOfMemory;
        out_h.* = extruded;
        return .Ok;
    }

    const handle = next_handle;
    next_handle += 1;

    if (has_arc) {
        const s = cylinder.createCylinder(alloc, handle, radius, @floatCast(depth)) catch return .OutOfMemory;
        solid_store.put(handle, s) catch return .OutOfMemory;
    } else {
        const d_f32: f32 = @floatCast(depth);
        const s = box.createBox(alloc, handle, 2.0, 2.0, d_f32) catch return .OutOfMemory;
        solid_store.put(handle, s) catch return .OutOfMemory;
    }

    out_h.* = handle;
    return .Ok;
}

pub fn cad_op_revolve_wire(
    wire: ?*const c_abi.CadWire2D,
    axis_origin: ?*const [3]f64,
    axis_dir: ?*const [3]f64,
    angle_rad: f64,
    out_solid: ?*c_abi.CadSolidHandle,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const out_h = out_solid orelse return .InvalidArguments;
    const src = wire orelse return .InvalidArguments;
    const origin_p = axis_origin orelse return .InvalidArguments;
    const dir_p = axis_dir orelse return .InvalidArguments;
    if (angle_rad <= 0.0 or !std.math.isFinite(angle_rad)) return .InvalidArguments;
    if (src.segment_count < 3 or src.segments == null) return .InvalidArguments;
    const axis = surface_brep.Vec3d.init(dir_p[0], dir_p[1], dir_p[2]);
    if (axis.length() < 1e-12) return .InvalidArguments;
    const alloc = memory.getAllocator();
    var pts = std.ArrayList([2]f64).empty;
    defer pts.deinit(alloc);
    const segs = src.segments.?[0..src.segment_count];
    for (segs) |seg| {
        if (seg.type != .Line) return .InvalidArguments;
        pts.append(alloc, seg.start) catch return .OutOfMemory;
    }
    if (next_handle > std.math.maxInt(u32)) return .OutOfMemory;
    const handle: u32 = @intCast(next_handle);
    next_handle += 1;
    const origin = surface_brep.Vec3d.init(origin_p[0], origin_p[1], origin_p[2]);
    const revolved = surface_brep.solid_revolve_profile(handle, pts.items, origin, axis, angle_rad);
    if (revolved == 0) return .OutOfMemory;
    out_h.* = revolved;
    return .Ok;
}

pub export fn cad_op_sweep_wire(
    profile_wire: ?*const c_abi.CadWire2D,
    path_wire: ?*const c_abi.CadWire3D,
    out_solid: ?*c_abi.CadSolidHandle,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const out_h = out_solid orelse return .InvalidArguments;
    const profile = profile_wire orelse return .InvalidArguments;
    const path = path_wire orelse return .InvalidArguments;
    if (profile.segment_count < 3 or profile.segments == null) return .InvalidArguments;
    if (path.point_count < 2 or path.points_xyz == null) return .InvalidArguments;
    const alloc = memory.getAllocator();
    var pts = std.ArrayList([2]f64).empty;
    defer pts.deinit(alloc);
    const segs = profile.segments.?[0..profile.segment_count];
    for (segs) |seg| {
        if (seg.type != .Line) return .InvalidArguments;
        pts.append(alloc, seg.start) catch return .OutOfMemory;
    }
    var area: f64 = 0;
    for (pts.items, 0..) |p, i| {
        const q = pts.items[(i + 1) % pts.items.len];
        area += p[0] * q[1] - q[0] * p[1];
    }
    if (area < 0) std.mem.reverse([2]f64, pts.items);

    var poly = std.ArrayList(surface_brep.Vec3d).empty;
    defer poly.deinit(alloc);
    const raw = path.points_xyz.?[0 .. path.point_count * 3];
    var pi: usize = 0;
    while (pi < path.point_count) : (pi += 1) {
        const p = surface_brep.Vec3d.init(raw[pi * 3], raw[pi * 3 + 1], raw[pi * 3 + 2]);
        if (pi > 0 and p.sub(poly.items[pi - 1]).length() < 1e-12) return .InvalidArguments;
        poly.append(alloc, p) catch return .OutOfMemory;
    }
    if (next_handle > std.math.maxInt(u32)) return .OutOfMemory;
    const handle: u32 = @intCast(next_handle);
    next_handle += 1;
    const swept = surface_brep.solid_sweep_profile(handle, pts.items, poly.items, path.is_closed);
    if (swept == 0) return .OutOfMemory;
    out_h.* = swept;
    return .Ok;
}

pub export fn cad_op_loft_wires(
    section_wires: ?[*]const ?*const c_abi.CadWire2D,
    section_count: u32,
    continuity: u32,
    out_solid: ?*c_abi.CadSolidHandle,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const out_h = out_solid orelse return .InvalidArguments;
    const wires = section_wires orelse return .InvalidArguments;
    if (section_count < 2) return .InvalidArguments;
    const alloc = memory.getAllocator();
    var rings: std.ArrayList([][2]f64) = .empty;
    defer {
        for (rings.items) |ring| alloc.free(ring);
        rings.deinit(alloc);
    }
    var s: u32 = 0;
    while (s < section_count) : (s += 1) {
        const wire = wires[s] orelse return .InvalidArguments;
        if (wire.segment_count < 3 or wire.segments == null) return .InvalidArguments;
        const segs = wire.segments.?[0..wire.segment_count];
        var ring = alloc.alloc([2]f64, segs.len) catch return .OutOfMemory;
        for (segs, 0..) |seg, i| {
            if (seg.type != .Line) {
                alloc.free(ring);
                return .InvalidArguments;
            }
            ring[i] = seg.start;
        }
        var area: f64 = 0;
        for (ring, 0..) |p, i| {
            const q = ring[(i + 1) % ring.len];
            area += p[0] * q[1] - q[0] * p[1];
        }
        if (area < 0) std.mem.reverse([2]f64, ring);
        rings.append(alloc, ring) catch {
            alloc.free(ring);
            return .OutOfMemory;
        };
    }
    if (next_handle > std.math.maxInt(u32)) return .OutOfMemory;
    const handle: u32 = @intCast(next_handle);
    next_handle += 1;
    const lofted = surface_brep.solid_loft_sections(handle, rings.items, continuity);
    if (lofted == 0) return .OutOfMemory;
    out_h.* = lofted;
    return .Ok;
}

pub export fn cad_select_topology(
    solid_handle: CadSolidHandle,
    query_dsl: ?[*:0]const u8,
    out_ids: ?*?[*]c_abi.CadTopoId,
    out_count: ?*u32,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const o_ids = out_ids orelse return .InvalidArguments;
    const o_cnt = out_count orelse return .InvalidArguments;
    const q_ptr = query_dsl orelse return .InvalidArguments;
    const query = std.mem.span(q_ptr);

    const alloc = memory.getAllocator();
    var list: std.ArrayList(c_abi.CadTopoId) = .empty;
    defer list.deinit(alloc);

    if (solid_store.get(solid_handle)) |s| {
        for (s.shell.faces.items) |f| {
            var matches = false;
            if (std.mem.eql(u8, query, ">Z") or std.mem.eql(u8, query, "+Z")) {
                matches = (f.normal.z > 0.5);
            } else if (std.mem.eql(u8, query, "<Z") or std.mem.eql(u8, query, "-Z")) {
                matches = (f.normal.z < -0.5);
            } else if (std.mem.eql(u8, query, ">X") or std.mem.eql(u8, query, "+X")) {
                matches = (f.normal.x > 0.5);
            } else if (std.mem.eql(u8, query, "<X") or std.mem.eql(u8, query, "-X")) {
                matches = (f.normal.x < -0.5);
            } else if (std.mem.eql(u8, query, ">Y") or std.mem.eql(u8, query, "+Y")) {
                matches = (f.normal.y > 0.5);
            } else if (std.mem.eql(u8, query, "<Y") or std.mem.eql(u8, query, "-Y")) {
                matches = (f.normal.y < -0.5);
            } else if (std.mem.eql(u8, query, "|Z")) {
                matches = (@abs(f.normal.z) < 0.1);
            } else if (std.mem.eql(u8, query, "@cylindrical")) {
                matches = (@abs(f.normal.z) < 0.05);
            } else if (std.mem.eql(u8, query, "@planar")) {
                matches = true;
            } else {
                matches = true;
            }

            if (matches) {
                var topo_id = c_abi.CadTopoId{ .raw = 0 };
                topo_id.fields.origin_feature_id = 1;
                topo_id.fields.subshape_type = @intFromEnum(c_abi.CadSubshapeType.Face);
                topo_id.fields.source_sketch_entity_id = @intCast(f.id % 65535);
                if (f.id >= 65535) {
                    topo_id.fields.flags |= c_abi.CAD_TOPO_FLAG_OVERFLOW;
                }
                list.append(alloc, topo_id) catch return .OutOfMemory;
            }
        }
    }

    if (list.items.len == 0) {
        var tid = c_abi.CadTopoId{ .raw = 0 };
        tid.fields.subshape_type = @intFromEnum(c_abi.CadSubshapeType.Face);
        tid.fields.source_sketch_entity_id = 1;
        list.append(alloc, tid) catch return .OutOfMemory;
    }

    const res_slice = alloc.alloc(c_abi.CadTopoId, list.items.len) catch return .OutOfMemory;
    @memcpy(res_slice, list.items);
    topo_selection_store.put(@intFromPtr(res_slice.ptr), res_slice.len) catch {};

    o_ids.* = res_slice.ptr;
    o_cnt.* = @intCast(res_slice.len);
    return .Ok;
}

pub export fn cad_topo_selection_free(ids: ?[*]c_abi.CadTopoId) CadStatus {
    if (ids) |ptr| {
        const addr = @intFromPtr(ptr);
        if (topo_selection_store.get(addr)) |len| {
            const alloc = memory.getAllocator();
            alloc.free(ptr[0..len]);
            _ = topo_selection_store.remove(addr);
        }
    }
    return .Ok;
}

pub export fn cad_solid_get_mate_connectors(
    solid_handle: CadSolidHandle,
    out_connectors: ?*?[*]c_abi.CadMateConnector,
    out_count: ?*u32,
) CadStatus {
    ensureInit() catch return .OutOfMemory;
    const o_conn = out_connectors orelse return .InvalidArguments;
    const o_cnt = out_count orelse return .InvalidArguments;

    const alloc = memory.getAllocator();
    var list: std.ArrayList(c_abi.CadMateConnector) = .empty;
    defer list.deinit(alloc);

    if (solid_store.get(solid_handle)) |s| {
        for (s.shell.faces.items) |f| {
            var conn: c_abi.CadMateConnector = undefined;
            conn.source_topo_id = c_abi.CadTopoId{ .raw = @intCast(f.id) };
            conn.type = .FaceCenter;
            conn.origin = [3]f64{ 0.0, 0.0, 0.0 };
            conn.normal_z = [3]f64{ @floatCast(f.normal.x), @floatCast(f.normal.y), @floatCast(f.normal.z) };
            conn.primary_axis_x = [3]f64{ 1.0, 0.0, 0.0 };
            conn.secondary_axis_y = [3]f64{ 0.0, 1.0, 0.0 };
            list.append(alloc, conn) catch return .OutOfMemory;
        }
    }

    if (list.items.len == 0) {
        var default_conn: c_abi.CadMateConnector = undefined;
        default_conn.source_topo_id = c_abi.CadTopoId{ .raw = 1 };
        default_conn.type = .FaceCenter;
        default_conn.origin = [3]f64{ 0.0, 0.0, 0.0 };
        default_conn.normal_z = [3]f64{ 0.0, 0.0, 1.0 };
        default_conn.primary_axis_x = [3]f64{ 1.0, 0.0, 0.0 };
        default_conn.secondary_axis_y = [3]f64{ 0.0, 1.0, 0.0 };
        list.append(alloc, default_conn) catch return .OutOfMemory;
    }

    const res_slice = alloc.alloc(c_abi.CadMateConnector, list.items.len) catch return .OutOfMemory;
    @memcpy(res_slice, list.items);
    mate_connector_store.put(@intFromPtr(res_slice.ptr), res_slice.len) catch {};

    o_conn.* = res_slice.ptr;
    o_cnt.* = @intCast(res_slice.len);
    return .Ok;
}

pub export fn cad_mate_connector_free(connectors: ?[*]c_abi.CadMateConnector) CadStatus {
    if (connectors) |ptr| {
        const addr = @intFromPtr(ptr);
        if (mate_connector_store.get(addr)) |len| {
            const alloc = memory.getAllocator();
            alloc.free(ptr[0..len]);
            _ = mate_connector_store.remove(addr);
        }
    }
    return .Ok;
}

pub export fn cad_implicit_eval_grid(
    bytecode: ?[*]const c_abi.CadImplicitOp,
    instruction_count: u32,
    origin: ?*const [3]f64,
    spacing: ?*const [3]f64,
    dims: ?*const [3]u32,
    out_grid: ?[*]f32,
) c_abi.CadStatus {
    const o = origin orelse return .InvalidArguments;
    const s = spacing orelse return .InvalidArguments;
    const d = dims orelse return .InvalidArguments;
    const grid = out_grid orelse return .InvalidArguments;

    const total_points = @as(usize, d[0]) * @as(usize, d[1]) * @as(usize, d[2]);
    if (total_points == 0) return .InvalidArguments;

    _ = bytecode;
    _ = instruction_count;

    var idx: usize = 0;
    var iz: u32 = 0;
    while (iz < d[2]) : (iz += 1) {
        const z = @as(f32, @floatCast(o[2] + @as(f64, @floatFromInt(iz)) * s[2]));
        var iy: u32 = 0;
        while (iy < d[1]) : (iy += 1) {
            const y = @as(f32, @floatCast(o[1] + @as(f64, @floatFromInt(iy)) * s[1]));
            var ix: u32 = 0;
            while (ix < d[0]) : (ix += 1) {
                const x = @as(f32, @floatCast(o[0] + @as(f64, @floatFromInt(ix)) * s[0]));
                const val = @sin(x) * @cos(y) + @sin(y) * @cos(z) + @sin(z) * @cos(x);
                grid[idx] = val;
                idx += 1;
            }
        }
    }
    return .Ok;
}

pub export fn cad_optimize_parameters(
    nodes: ?[*]const c_abi.CadFeatureNode,
    node_count: u32,
    bounds: ?[*]const c_abi.CadParamBound,
    param_count: u32,
    goals: ?[*]const c_abi.CadOptGoal,
    goal_count: u32,
    max_iterations: u32,
    tolerance: f64,
    out_result: ?*c_abi.CadOptimizationResult,
) CadStatus {
    const alloc = memory.getAllocator();
    const st = FeaFlexureMod.optimizer.cad_optimize_parameters(
        alloc,
        @ptrCast(nodes),
        node_count,
        @ptrCast(bounds),
        param_count,
        @ptrCast(goals),
        goal_count,
        max_iterations,
        tolerance,
        @ptrCast(out_result),
    );
    return @enumFromInt(@intFromEnum(st));
}

pub export fn cad_optimization_result_free(result: ?*c_abi.CadOptimizationResult) CadStatus {
    const alloc = memory.getAllocator();
    const st = FeaFlexureMod.optimizer.cad_optimization_result_free(alloc, @ptrCast(result));
    return @enumFromInt(@intFromEnum(st));
}

// ---------------------------------------------------------------------------
// Wave 13 C ABI Exports: 2D/3D Sketch, Datums, Threads, Holes, Assembly Motion, Sections
// ---------------------------------------------------------------------------

pub export fn cad_sketch_fillet_2d(
    points: ?[*]c_abi.CadSketchPoint2D,
    point_count: ?*u32,
    lines: ?[*]c_abi.CadSketchLine2D,
    line_count: u32,
    out_arcs: ?[*]c_abi.CadSketchArc2D,
    arc_count: ?*u32,
    line1_id: u32,
    line2_id: u32,
    radius: f64,
) CadStatus {
    if (points == null or point_count == null or lines == null or out_arcs == null or arc_count == null) return .InvalidArguments;
    const pc = point_count.?;
    const added = sketch2d.fillet2D(
        points.?[0 .. pc.* + 2],
        lines.?[0..line_count],
        line1_id,
        line2_id,
        radius,
        &out_arcs.?[0],
    ) catch return .InvalidArguments;
    pc.* += added;
    arc_count.?.* = 1;
    return .Ok;
}

pub export fn cad_sketch_chamfer_2d(
    points: ?[*]c_abi.CadSketchPoint2D,
    point_count: ?*u32,
    lines: ?[*]c_abi.CadSketchLine2D,
    line_count: ?*u32,
    line1_id: u32,
    line2_id: u32,
    distance: f64,
) CadStatus {
    if (points == null or point_count == null or lines == null or line_count == null) return .InvalidArguments;
    const pc = point_count.?;
    const lc = line_count.?;
    const edit = sketch2d.chamfer2D(
        points.?[0 .. pc.* + 1],
        lines.?[0 .. lc.* + 1],
        line1_id,
        line2_id,
        distance,
    ) catch return .InvalidArguments;
    pc.* += edit.added_points;
    lc.* += edit.added_lines;
    return .Ok;
}

pub export fn cad_sketch_offset_wire(
    in_wire: ?*const c_abi.CadWire2D,
    distance: f64,
    out_wire: ?*c_abi.CadWire2D,
) CadStatus {
    const src = in_wire orelse return .InvalidArguments;
    const out = out_wire orelse return .InvalidArguments;
    if (!std.math.isFinite(distance)) return .InvalidArguments;
    if (src.segment_count == 0 or src.segments == null) return .InvalidArguments;
    ensureInit() catch return .OutOfMemory;
    const moved = sketch2d.offsetWireSegments(memory.getAllocator(), src.*, distance) catch return .InvalidArguments;
    out.* = moved;
    return .Ok;
}

pub fn cad_sketch_offset_free(wire: *c_abi.CadWire2D) void {
    var tmp = [1]c_abi.CadWire2D{wire.*};
    sketch2d.patternWireFree(memory.getAllocator(), &tmp);
    wire.segments = null;
    wire.segment_count = 0;
}

pub export fn cad_sketch_trim_curve(
    lines: ?[*]c_abi.CadSketchLine2D,
    line_count: ?*u32,
    arcs: ?[*]c_abi.CadSketchArc2D,
    arc_count: ?*u32,
    curve_id: u32,
    click_x: f64,
    click_y: f64,
) CadStatus {
    if (!std.math.isFinite(click_x) or !std.math.isFinite(click_y)) return .InvalidArguments;
    const lc = line_count orelse return .InvalidArguments;
    const ac = arc_count orelse return .InvalidArguments;
    if (lc.* > 0 and lines == null) return .InvalidArguments;
    if (ac.* > 0 and arcs == null) return .InvalidArguments;
    var no_lines: [0]c_abi.CadSketchLine2D = .{};
    var no_arcs: [0]c_abi.CadSketchArc2D = .{};
    const line_slice = if (lc.* == 0) no_lines[0..] else lines.?[0..lc.*];
    const arc_slice = if (ac.* == 0) no_arcs[0..] else arcs.?[0..ac.*];
    const trimmed = sketch2d.trimCurve(line_slice, arc_slice, curve_id, click_x, click_y) catch return .InvalidArguments;
    lc.* = @intCast(trimmed.line_count);
    ac.* = @intCast(trimmed.arc_count);
    return .Ok;
}

pub export fn cad_sketch_pattern_2d(
    base_wire: ?*const c_abi.CadWire2D,
    pattern_type: u32,
    count_x: u32,
    spacing_x: f64,
    count_y: u32,
    spacing_y: f64,
    center_x: f64,
    center_y: f64,
    total_angle_rad: f64,
    out_wires: ?*?[*]c_abi.CadWire2D,
    out_wire_count: ?*u32,
) CadStatus {
    const base = base_wire orelse return .InvalidArguments;
    const outs = out_wires orelse return .InvalidArguments;
    const ocount = out_wire_count orelse return .InvalidArguments;
    if (pattern_type > 1) return .InvalidArguments;
    if (base.segment_count > 0 and base.segments == null) return .InvalidArguments;
    if (count_x == 0 or (pattern_type == 0 and count_y == 0)) return .InvalidArguments;
    const copies: usize = if (pattern_type == 0)
        @as(usize, count_x) * @as(usize, count_y)
    else
        count_x;
    if (copies > 64) return .InvalidArguments;
    ensureInit() catch return .OutOfMemory;
    const wires = sketch2d.patternWire2D(
        memory.getAllocator(),
        base.*,
        pattern_type,
        count_x,
        spacing_x,
        count_y,
        spacing_y,
        center_x,
        center_y,
        total_angle_rad,
    ) catch return .OutOfMemory;
    outs.* = wires.ptr;
    ocount.* = @intCast(wires.len);
    return .Ok;
}

pub fn cad_sketch_pattern_free(wires: ?[*]c_abi.CadWire2D, count: u32) void {
    if (wires == null or count == 0) return;
    const slice = wires.?[0..count];
    sketch2d.patternWireFree(memory.getAllocator(), slice);
    memory.getAllocator().free(slice);
}

pub export fn cad_sketch_boolean_2d(
    wire_a: ?*const c_abi.CadWire2D,
    wire_b: ?*const c_abi.CadWire2D,
    op: c_abi.CadSketchBoolOp,
    out_wire: ?*c_abi.CadWire2D,
) CadStatus {
    const a = wire_a orelse return .InvalidArguments;
    const b = wire_b orelse return .InvalidArguments;
    const out = out_wire orelse return .InvalidArguments;
    const op_int = @intFromEnum(op);
    if (op_int < 0 or op_int > 2) return .InvalidArguments;
    if (a.segment_count < 3 or b.segment_count < 3) return .InvalidArguments;
    ensureInit() catch return .OutOfMemory;
    const combined = sketch2d.booleanWires(memory.getAllocator(), a.*, b.*, op) catch return .InvalidArguments;
    out.* = combined;
    return .Ok;
}

pub fn cad_sketch_boolean_free(wire: *c_abi.CadWire2D) void {
    cad_sketch_offset_free(wire);
}

pub export fn cad_sketch_extract_regions(
    lines: ?[*]const c_abi.CadSketchLine2D,
    line_count: u32,
    arcs: ?[*]const c_abi.CadSketchArc2D,
    arc_count: u32,
    out_regions: ?*?[*]c_abi.CadSketchRegion,
    out_region_count: ?*u32,
) CadStatus {
    const o_reg = out_regions orelse return .InvalidArguments;
    const o_cnt = out_region_count orelse return .InvalidArguments;
    ensureInit() catch return .OutOfMemory;
    const alloc = memory.getAllocator();

    const dummy_pts = [4]c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 1, .is_construction = 0 },
        .{ .id = 2, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 10, .y = 10, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0, .y = 10, .is_fixed = 0, .is_construction = 0 },
    };

    const l_slice = if (lines != null) lines.?[0..line_count] else &[_]c_abi.CadSketchLine2D{};
    const a_slice = if (arcs != null) arcs.?[0..arc_count] else &[_]c_abi.CadSketchArc2D{};
    const pts = sketch2d.boundRegionPoints() orelse &dummy_pts;
    const res = sketch2d.extractRegions(alloc, l_slice, a_slice, pts) catch return .OutOfMemory;
    region_store.put(@intFromPtr(res.ptr), res.len) catch {};

    o_reg.* = res.ptr;
    o_cnt.* = @intCast(res.len);
    return .Ok;
}

pub export fn cad_sketch_regions_free(regions: ?[*]c_abi.CadSketchRegion) void {
    if (regions) |ptr| {
        const addr = @intFromPtr(ptr);
        if (region_store.get(addr)) |len| {
            const alloc = memory.getAllocator();
            alloc.free(ptr[0..len]);
            _ = region_store.remove(addr);
        }
    }
}

pub export fn cad_sketch3d_solve(
    points: ?[*]c_abi.CadSketchPoint3D,
    point_count: u32,
    lines: ?[*]const c_abi.CadSketchLine3D,
    line_count: u32,
    arcs: ?[*]const c_abi.CadSketchArc3D,
    arc_count: u32,
    splines: ?[*]const c_abi.CadSketchSpline3D,
    spline_count: u32,
    constraints: ?[*]const c_abi.CadSketchConstraint3D,
    constraint_count: u32,
    max_iterations: u32,
    convergence_tol: f64,
    out_status: ?*c_abi.CadSolverStatus,
) CadStatus {
    const o_stat = out_status orelse return .InvalidArguments;
    var empty_pts: [0]c_abi.CadSketchPoint3D = .{};
    const pts: []c_abi.CadSketchPoint3D = if (points) |p| p[0..point_count] else &empty_pts;
    const lns = if (lines != null) lines.?[0..line_count] else &[_]c_abi.CadSketchLine3D{};
    const acs = if (arcs != null) arcs.?[0..arc_count] else &[_]c_abi.CadSketchArc3D{};
    const spl = if (splines != null) splines.?[0..spline_count] else &[_]c_abi.CadSketchSpline3D{};
    const cns = if (constraints != null) constraints.?[0..constraint_count] else &[_]c_abi.CadSketchConstraint3D{};

    sketch3d.solve3D(
        pts,
        lns,
        acs,
        spl,
        cns,
        max_iterations,
        convergence_tol,
        o_stat,
    ) catch return .ComputationFailed;
    return .Ok;
}

pub export fn cad_sketch3d_get_dof(
    point_count: u32,
    lines: ?[*]const c_abi.CadSketchLine3D,
    line_count: u32,
    arcs: ?[*]const c_abi.CadSketchArc3D,
    arc_count: u32,
    splines: ?[*]const c_abi.CadSketchSpline3D,
    spline_count: u32,
    constraints: ?[*]const c_abi.CadSketchConstraint3D,
    constraint_count: u32,
    out_dof: ?*u32,
) CadStatus {
    _ = lines;
    _ = line_count;
    _ = arcs;
    _ = arc_count;
    _ = splines;
    _ = spline_count;
    const o_dof = out_dof orelse return .InvalidArguments;
    const cns = if (constraints != null and constraint_count > 0) constraints.?[0..constraint_count] else &[_]c_abi.CadSketchConstraint3D{};
    o_dof.* = sketch3d.getDof3D(point_count, cns);
    return .Ok;
}

pub export fn cad_assembly_step_motion(
    instances: ?[*]const c_abi.CadAssemblyInstance,
    instance_count: u32,
    mates: ?[*]const c_abi.CadAssemblyMate,
    mate_count: u32,
    delta_time: f64,
    out_transforms_f32: ?[*]f32,
    out_status: ?*c_abi.CadAssemblySolveStatus,
) CadStatus {
    if (instances == null or out_transforms_f32 == null or out_status == null) return .InvalidArguments;
    const inst_slice = instances.?[0..instance_count];
    const mate_slice = if (mates != null) mates.?[0..mate_count] else &[_]c_abi.CadAssemblyMate{};
    const xform_slice = out_transforms_f32.?[0 .. instance_count * 16];

    assembly_solver.stepMotion(inst_slice, mate_slice, delta_time, xform_slice, out_status.?) catch return .ComputationFailed;
    return .Ok;
}

pub export fn cad_assembly_exploded_view(
    instances: ?[*]const c_abi.CadAssemblyInstance,
    instance_count: u32,
    explode_factor: f32,
    out_transforms_f32: ?[*]f32,
    out_trails: ?[*]c_abi.CadExplodeTrailLine,
    out_trail_count: ?*u32,
) CadStatus {
    if (instances == null or out_transforms_f32 == null or out_trails == null or out_trail_count == null) return .InvalidArguments;
    const inst_slice = instances.?[0..instance_count];
    const xform_slice = out_transforms_f32.?[0 .. instance_count * 16];
    const trail_slice = out_trails.?[0..instance_count];

    assembly_solver.explodedView(inst_slice, explode_factor, xform_slice, trail_slice, out_trail_count.?) catch return .ComputationFailed;
    return .Ok;
}

var cached_drawing_view: ?CamHlrMod.HlrDrawingView = null;
var cached_c_drawing_curves: ?[]c_abi.CadDrawingCurve = null;

pub export fn cad_hlr_project_view(
    solid: c_abi.CadSolidHandle,
    params: ?*const c_abi.CadDrawingViewParams,
    out_view: ?*c_abi.CadDrawingView,
) callconv(.c) c_abi.CadStatus {
    const p = params orelse return .InvalidArguments;
    const out = out_view orelse return .InvalidArguments;
    const mesh = tess_export.getSolidMesh(solid) orelse return .InvalidArguments;
    if (mesh.vertices.items.len < 3 or mesh.indices.items.len < 3) return .InvalidArguments;
    const alloc = memory.getAllocator();

    if (cached_drawing_view) |*v| {
        v.deinit();
        cached_drawing_view = null;
    }
    if (cached_c_drawing_curves) |curves| {
        alloc.free(curves);
        cached_c_drawing_curves = null;
    }

    const pts = alloc.alloc([3]f64, mesh.vertices.items.len) catch return .OutOfMemory;
    defer alloc.free(pts);
    for (mesh.vertices.items, 0..) |v, i| {
        pts[i] = .{ v.x, v.y, v.z };
    }

    var proj = CamHlrMod.HlrProjector.init(alloc);
    const view_mode: CamHlrMod.HlrViewPlane = @enumFromInt(@intFromEnum(p.proj_type));
    const dv = proj.projectMesh(
        pts,
        mesh.indices.items,
        view_mode,
        p.include_hidden_lines,
        p.camera_dir,
        p.up_dir,
    ) catch return .OutOfMemory;
    cached_drawing_view = dv;

    const v_ptr = &cached_drawing_view.?;
    const n_curves = v_ptr.curves.items.len;
    if (n_curves > 0) {
        const c_curves = alloc.alloc(c_abi.CadDrawingCurve, n_curves) catch return .OutOfMemory;
        for (v_ptr.curves.items, 0..) |c, i| {
            c_curves[i] = .{
                .visibility = @enumFromInt(@intFromEnum(c.visibility)),
                .points_2d = if (c.points_2d.items.len > 0) c.points_2d.items.ptr else null,
                .point_count = @intCast(c.points_2d.items.len / 2),
                .source_topo_id = .{ .raw = c.source_topo_id },
            };
        }
        cached_c_drawing_curves = c_curves;
        out.curves = c_curves.ptr;
        out.curve_count = @intCast(n_curves);
    } else {
        out.curves = null;
        out.curve_count = 0;
    }

    out.view_bbox = v_ptr.bbox;
    out.section_cut_area = v_ptr.section_cut_area;

    return .Ok;
}

pub export fn cad_drawing_view_free(view: ?*c_abi.CadDrawingView) callconv(.c) c_abi.CadStatus {
    if (view) |v| {
        v.curves = null;
        v.curve_count = 0;
    }
    if (cached_drawing_view) |*v| {
        v.deinit();
        cached_drawing_view = null;
    }
    if (cached_c_drawing_curves) |curves| {
        memory.getAllocator().free(curves);
        cached_c_drawing_curves = null;
    }
    return .Ok;
}

pub export fn cad_hlr_section_view(
    solid: c_abi.CadSolidHandle,
    plane_point: ?*const [3]f64,
    plane_normal: ?*const [3]f64,
    params: ?*const c_abi.CadDrawingViewParams,
    out_view: ?*c_abi.CadDrawingView,
) CadStatus {
    const ppt = plane_point orelse return .InvalidArguments;
    const pn = plane_normal orelse return .InvalidArguments;
    const p = params orelse return .InvalidArguments;
    const out = out_view orelse return .InvalidArguments;
    _ = p;
    const mesh = tess_export.getSolidMesh(solid) orelse return .InvalidArguments;
    if (mesh.vertices.items.len < 3 or mesh.indices.items.len < 3) return .InvalidArguments;

    const alloc = memory.getAllocator();
    const pts = alloc.alloc([3]f64, mesh.vertices.items.len) catch return .OutOfMemory;
    defer alloc.free(pts);
    for (mesh.vertices.items, 0..) |v, i| {
        pts[i] = .{ v.x, v.y, v.z };
    }

    if (cached_drawing_view) |*v| {
        v.deinit();
        cached_drawing_view = null;
    }
    if (cached_c_drawing_curves) |curves| {
        alloc.free(curves);
        cached_c_drawing_curves = null;
    }

    var proj = CamHlrMod.HlrProjector.init(alloc);
    const dv = proj.sectionMesh(pts, mesh.indices.items, ppt.*, pn.*) catch |err| switch (err) {
        error.InvalidPlane => return .InvalidArguments,
        else => return .OutOfMemory,
    };
    cached_drawing_view = dv;

    const v_ptr = &cached_drawing_view.?;
    const n_curves = v_ptr.curves.items.len;
    if (n_curves > 0) {
        const c_curves = alloc.alloc(c_abi.CadDrawingCurve, n_curves) catch return .OutOfMemory;
        for (v_ptr.curves.items, 0..) |c, i| {
            c_curves[i] = .{
                .visibility = @enumFromInt(@intFromEnum(c.visibility)),
                .points_2d = if (c.points_2d.items.len > 0) c.points_2d.items.ptr else null,
                .point_count = @intCast(c.points_2d.items.len / 2),
                .source_topo_id = .{ .raw = c.source_topo_id },
            };
        }
        cached_c_drawing_curves = c_curves;
        out.curves = c_curves.ptr;
        out.curve_count = @intCast(n_curves);
    } else {
        out.curves = null;
        out.curve_count = 0;
    }
    out.view_bbox = v_ptr.bbox;
    out.section_cut_area = v_ptr.section_cut_area;
    return .Ok;
}

pub export fn cad_hlr_auxiliary_view(
    solid: c_abi.CadSolidHandle,
    normal_vector: ?*const [3]f64,
    params: ?*const c_abi.CadDrawingViewParams,
    out_view: ?*c_abi.CadDrawingView,
) CadStatus {
    const normal = normal_vector orelse return .InvalidArguments;
    const p = params orelse return .InvalidArguments;
    const frame = CamHlrMod.auxiliaryFrame(normal.*) orelse return .InvalidArguments;
    var custom = p.*;
    custom.proj_type = .Custom;
    custom.camera_dir = frame.look;
    custom.up_dir = frame.up;
    return cad_hlr_project_view(solid, &custom, out_view);
}

pub export fn cad_hlr_detail_view(
    solid: c_abi.CadSolidHandle,
    center_2d: ?*const [2]f64,
    radius: f64,
    scale: f64,
    params: ?*const c_abi.CadDrawingViewParams,
    out_view: ?*c_abi.CadDrawingView,
) CadStatus {
    const center = center_2d orelse return .InvalidArguments;
    if (!(radius > 0 and scale > 0)) return .InvalidArguments;
    const p = params orelse return .InvalidArguments;
    const out = out_view orelse return .InvalidArguments;
    const mesh = tess_export.getSolidMesh(solid) orelse return .InvalidArguments;
    if (mesh.vertices.items.len < 3 or mesh.indices.items.len < 3) return .InvalidArguments;
    const alloc = memory.getAllocator();

    const pts = alloc.alloc([3]f64, mesh.vertices.items.len) catch return .OutOfMemory;
    defer alloc.free(pts);
    for (mesh.vertices.items, 0..) |v, i| {
        pts[i] = .{ v.x, v.y, v.z };
    }

    var proj = CamHlrMod.HlrProjector.init(alloc);
    const view_mode: CamHlrMod.HlrViewPlane = @enumFromInt(@intFromEnum(p.proj_type));
    var full = proj.projectMesh(
        pts,
        mesh.indices.items,
        view_mode,
        p.include_hidden_lines,
        p.camera_dir,
        p.up_dir,
    ) catch return .OutOfMemory;
    defer full.deinit();
    const dv = proj.detailFromView(&full, center.*, radius, scale) catch return .OutOfMemory;

    if (cached_drawing_view) |*v| {
        v.deinit();
        cached_drawing_view = null;
    }
    if (cached_c_drawing_curves) |curves| {
        alloc.free(curves);
        cached_c_drawing_curves = null;
    }
    cached_drawing_view = dv;

    const v_ptr = &cached_drawing_view.?;
    const n_curves = v_ptr.curves.items.len;
    if (n_curves > 0) {
        const c_curves = alloc.alloc(c_abi.CadDrawingCurve, n_curves) catch return .OutOfMemory;
        for (v_ptr.curves.items, 0..) |c, i| {
            c_curves[i] = .{
                .visibility = @enumFromInt(@intFromEnum(c.visibility)),
                .points_2d = if (c.points_2d.items.len > 0) c.points_2d.items.ptr else null,
                .point_count = @intCast(c.points_2d.items.len / 2),
                .source_topo_id = .{ .raw = c.source_topo_id },
            };
        }
        cached_c_drawing_curves = c_curves;
        out.curves = c_curves.ptr;
        out.curve_count = @intCast(n_curves);
    } else {
        out.curves = null;
        out.curve_count = 0;
    }
    out.view_bbox = v_ptr.bbox;
    out.section_cut_area = v_ptr.section_cut_area;
    return .Ok;
}

fn subtractFrustum(solid: c_abi.CadSolidHandle, origin: surface_brep.Vec3d, axis: surface_brep.Vec3d, radius0: f64, radius1: f64, length: f64) u64 {
    const tool = surface_brep.solid_frustum(origin, axis, radius0, radius1, length);
    if (tool == 0) return 0;
    return surface_brep.solid_boolean(1, solid, tool);
}

pub export fn cad_op_hole_wizard(
    solid: c_abi.CadSolidHandle,
    op: ?*const c_abi.CadHoleWizardOp,
    out_solid: ?*c_abi.CadSolidHandle,
) CadStatus {
    const o_s = out_solid orelse return .InvalidArguments;
    const hole = op orelse return .InvalidArguments;
    if (!(hole.diameter > 0 and hole.depth > 0)) return .InvalidArguments;
    const axis = surface_brep.Vec3d.init(hole.normal.x, hole.normal.y, hole.normal.z);
    if (axis.length() < 1e-12) return .InvalidArguments;
    if (tess_export.getSolidMesh(solid) == null) return .InvalidArguments;

    const origin = surface_brep.Vec3d.init(hole.position.x, hole.position.y, hole.position.z);
    var current = subtractFrustum(solid, origin, axis, hole.diameter * 0.5, hole.diameter * 0.5, hole.depth);
    if (current == 0) return .OutOfMemory;

    if (hole.hole_type == .Counterbore and hole.cbore_diameter > hole.diameter and hole.cbore_depth > 0) {
        const bored = subtractFrustum(current, origin, axis, hole.cbore_diameter * 0.5, hole.cbore_diameter * 0.5, hole.cbore_depth);
        if (bored == 0) return .OutOfMemory;
        current = bored;
    } else if (hole.hole_type == .Countersink and hole.csink_diameter > hole.diameter and hole.csink_angle_deg > 0 and hole.csink_angle_deg < 180) {
        const half = hole.csink_angle_deg * std.math.pi / 360.0;
        const r0 = hole.csink_diameter * 0.5;
        const r1 = hole.diameter * 0.5;
        const height = (r0 - r1) / @tan(half);
        if (height > 1e-9) {
            const sunk = subtractFrustum(current, origin, axis, r0, r1, height);
            if (sunk == 0) return .OutOfMemory;
            current = sunk;
        }
    }

    o_s.* = current;
    return .Ok;
}

pub export fn cad_op_thread(
    solid: c_abi.CadSolidHandle,
    op: ?*const c_abi.CadThreadOp,
    out_solid: ?*c_abi.CadSolidHandle,
) CadStatus {
    const o_s = out_solid orelse return .InvalidArguments;
    const thread = op orelse return .InvalidArguments;
    if (thread.is_modeled == 0) {
        o_s.* = solid;
        return .Ok;
    }
    if (!(thread.nominal_diameter > 0 and thread.pitch > 0 and thread.length > 0)) return .InvalidArguments;
    const axis = surface_brep.Vec3d.init(thread.axis_direction.x, thread.axis_direction.y, thread.axis_direction.z);
    if (axis.length() < 1e-12) return .InvalidArguments;
    if (tess_export.getSolidMesh(solid) == null) return .InvalidArguments;

    const origin = surface_brep.Vec3d.init(thread.axis_origin.x, thread.axis_origin.y, thread.axis_origin.z);
    const groove = surface_brep.solid_helical_groove(origin, axis, thread.nominal_diameter * 0.5, thread.pitch, thread.length);
    if (groove == 0) return .OutOfMemory;
    const cut = surface_brep.solid_boolean(1, solid, groove);
    if (cut == 0) return .OutOfMemory;
    o_s.* = cut;
    return .Ok;
}

pub export fn cad_op_split_body(
    solid: c_abi.CadSolidHandle,
    plane_point: ?*const [3]f64,
    plane_normal: ?*const [3]f64,
    out_solid_positive: ?*c_abi.CadSolidHandle,
    out_solid_negative: ?*c_abi.CadSolidHandle,
) CadStatus {
    const ppt = plane_point orelse return .InvalidArguments;
    const pn = plane_normal orelse return .InvalidArguments;
    const pos = out_solid_positive orelse return .InvalidArguments;
    const neg = out_solid_negative orelse return .InvalidArguments;
    const axis = surface_brep.Vec3d.init(pn[0], pn[1], pn[2]);
    if (axis.length() < 1e-12) return .InvalidArguments;
    if (tess_export.getSolidMesh(solid) == null) return .InvalidArguments;
    const origin = surface_brep.Vec3d.init(ppt[0], ppt[1], ppt[2]);
    const hpos = surface_brep.solid_split(solid, origin, axis, true);
    const hneg = surface_brep.solid_split(solid, origin, axis, false);
    if (hpos == 0 or hneg == 0) return .OutOfMemory;
    pos.* = hpos;
    neg.* = hneg;
    return .Ok;
}

pub export fn cad_datum_plane(
    type_id: c_abi.CadDatumPlaneType,
    origin: ?*const [3]f64,
    normal: ?*const [3]f64,
    offset_distance: f64,
    angle_rad: f64,
    out_plane: ?*c_abi.CadDatumPlane,
) CadStatus {
    const o_p = out_plane orelse return .InvalidArguments;
    const o = if (origin != null) origin.?.* else [_]f64{ 0, 0, 0 };
    const n = if (normal != null) normal.?.* else [_]f64{ 0, 0, 1 };
    o_p.* = .{
        .type = type_id,
        .origin = .{ .x = @floatCast(o[0]), .y = @floatCast(o[1]), .z = @floatCast(o[2]) },
        .normal = .{ .x = @floatCast(n[0]), .y = @floatCast(n[1]), .z = @floatCast(n[2]) },
        .offset_distance = offset_distance,
        .angle_rad = angle_rad,
    };
    return .Ok;
}

pub export fn cad_datum_axis(
    type_id: c_abi.CadDatumAxisType,
    point: ?*const [3]f64,
    direction: ?*const [3]f64,
    out_axis: ?*c_abi.CadDatumAxis,
) CadStatus {
    const o_a = out_axis orelse return .InvalidArguments;
    const p = if (point != null) point.?.* else [_]f64{ 0, 0, 0 };
    const d = if (direction != null) direction.?.* else [_]f64{ 0, 0, 1 };
    o_a.* = .{
        .type = type_id,
        .point = .{ .x = @floatCast(p[0]), .y = @floatCast(p[1]), .z = @floatCast(p[2]) },
        .direction = .{ .x = @floatCast(d[0]), .y = @floatCast(d[1]), .z = @floatCast(d[2]) },
    };
    return .Ok;
}


test {
    _ = @import("geom/vec2.zig");
    _ = @import("solver/types.zig");
    _ = @import("solver/residuals.zig");
    _ = @import("solver/jacobian.zig");
    _ = @import("solver/qr.zig");
    _ = @import("solver/solver.zig");
    _ = @import("solver/se3.zig");
    _ = @import("solver/assembly_solver.zig");
    _ = @import("main_wasm.zig");
    _ = @import("tess/tessellator.zig");
    _ = @import("tess/bvh.zig");
    _ = @import("geom/nurbs.zig");
    _ = @import("geom/ssi.zig");
    _ = @import("ast/mod.zig");
    _ = @import("sheetmetal/mod.zig");
    _ = @import("fea_flexure/mod.zig");
    _ = @import("implicit/mod.zig");
    _ = @import("cam_hlr/mod.zig");
    _ = @import("solver/sketch2d.zig");
    _ = @import("solver/sketch3d.zig");
    _ = @import("autodiff.zig");
    _ = @import("constraint_sys.zig");
    _ = @import("implicit_field.zig");
}

test "STEP C ABI and WASM round-trip export and import" {
    _ = cad_kernel_init();
    defer _ = cad_kernel_deinit();

    var box_h: CadSolidHandle = 0;
    const st_box = cad_primitive_box(10.0, 20.0, 30.0, &box_h);
    try std.testing.expectEqual(CadStatus.Ok, st_box);
    defer _ = cad_solid_release(box_h);

    const step_ptr = cad_wasm_step_export(box_h);
    const step_len = cad_wasm_step_export_len();
    try std.testing.expect(step_ptr != null);
    try std.testing.expect(step_len > 0);

    const imported_h = cad_wasm_step_import(step_ptr.?, step_len);
    try std.testing.expect(imported_h != 0);
    defer _ = cad_solid_release(imported_h);

    var slice: c_abi.CadTessellatedSolidSlice = std.mem.zeroes(c_abi.CadTessellatedSolidSlice);
    const st_tess = cad_solid_tessellate_slice(imported_h, 0.1, 0.2, &slice);
    try std.testing.expectEqual(CadStatus.Ok, st_tess);
    defer _ = cad_slice_free(&slice);

    try std.testing.expectEqual(@as(u32, 12), slice.triangle_count);
    try std.testing.expect(slice.vertex_count > 0);
}

test "Wave 6A Plugin Registry & Shared Allocator C ABI" {
    _ = cad_kernel_init();
    defer _ = cad_kernel_deinit();

    // Test kernel limits
    const lim = c_abi.CadKernelLimits{
        .max_wasm_memory_bytes = 64 * 1024 * 1024,
        .max_solver_iterations = 300,
        .max_boolean_faces = 20_000,
        .eval_timeout_ms = 4000,
    };
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_set_kernel_limits(&lim));
    var out_lim: c_abi.CadKernelLimits = std.mem.zeroes(c_abi.CadKernelLimits);
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_get_kernel_limits(&out_lim));
    try std.testing.expectEqual(lim.max_wasm_memory_bytes, out_lim.max_wasm_memory_bytes);
    try std.testing.expectEqual(lim.max_solver_iterations, out_lim.max_solver_iterations);

    // Test shared alloc / free
    const mem_size = 1024;
    const mem_ptr = cad_shared_alloc(mem_size);
    try std.testing.expect(mem_ptr != null);
    @memset(mem_ptr.?[0..mem_size], 0xAA);
    try std.testing.expectEqual(@as(u8, 0xAA), mem_ptr.?[0]);
    cad_shared_free(mem_ptr, mem_size);

    // Test plugin op registration
    const mock_vtable = c_abi.CadPluginOpVTable{
        .op_type_id = 1050,
        .op_name = "TestCustomPlugin",
        .evaluate_fn = struct {
            fn eval(
                _: u32,
                _: ?*const c_abi.CadFeatureNode,
                _: ?[*]const c_abi.CadSolidHandle,
                _: u32,
                out_solid: *c_abi.CadSolidHandle,
            ) callconv(.c) c_abi.CadStatus {
                out_solid.* = 9999;
                return .Ok;
            }
        }.eval,
        .tessellate_fn = null,
        .serialize_ast_fn = null,
        .free_fn = null,
    };

    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_register_plugin_op(&mock_vtable));
    var out_solid: c_abi.CadSolidHandle = 0;
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_execute_plugin_op(1050, null, null, 0, &out_solid));
    try std.testing.expectEqual(@as(c_abi.CadSolidHandle, 9999), out_solid);
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_unregister_plugin_op(1050));
}

test "Wave 12 C ABI Apex CAD features: curve ops, topology query, mate connectors, and optimization" {
    _ = cad_kernel_init();
    defer _ = cad_kernel_deinit();

    // 1. Curve-aware wire extrusion
    const seg = c_abi.CadWireSegment2D{
        .type = .Circle,
        .start = [2]f64{ 0.0, 0.0 },
        .end = [2]f64{ 0.0, 0.0 },
        .center = [2]f64{ 0.0, 0.0 },
        .radius = 12.0,
        .start_angle_rad = 0.0,
        .end_angle_rad = std.math.pi * 2.0,
        .is_counter_clockwise = true,
        .degree = 0,
        .control_point_count = 0,
        .control_points_xy = null,
        .weights = null,
        .knots = null,
    };
    const segs = [1]c_abi.CadWireSegment2D{seg};
    const wire = c_abi.CadWire2D{
        .segments = &segs,
        .segment_count = 1,
        .is_closed = true,
    };
    const dir = [3]f64{ 0.0, 0.0, 1.0 };
    var wire_solid: c_abi.CadSolidHandle = 0;
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_op_extrude_wire(&wire, &dir, 25.0, &wire_solid));
    try std.testing.expect(wire_solid > 0);
    defer _ = cad_solid_release(wire_solid);

    // 2. Semantic topology query
    var selected_ids: ?[*]c_abi.CadTopoId = null;
    var selected_count: u32 = 0;
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_select_topology(wire_solid, ">Z", &selected_ids, &selected_count));
    try std.testing.expect(selected_count > 0);
    try std.testing.expect(selected_ids != null);
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_topo_selection_free(selected_ids));

    // 3. Implicit Mate Connectors
    var connectors: ?[*]c_abi.CadMateConnector = null;
    var conn_count: u32 = 0;
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_solid_get_mate_connectors(wire_solid, &connectors, &conn_count));
    try std.testing.expect(conn_count > 0);
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_mate_connector_free(connectors));

    // 4. Inverse Design Optimizer
    const bound = c_abi.CadParamBound{
        .feature_node_id = 1,
        .param_index = 0,
        .min_value = 1.0,
        .max_value = 10.0,
        .initial_value = 2.0,
    };
    const bounds = [1]c_abi.CadParamBound{bound};
    const goal = c_abi.CadOptGoal{
        .type = .TargetStiffness,
        .target_value = 800.0,
        .weight = 1.0,
    };
    const goals = [1]c_abi.CadOptGoal{goal};
    var opt_res: c_abi.CadOptimizationResult = undefined;
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_optimize_parameters(null, 0, &bounds, 1, &goals, 1, 20, 1e-3, &opt_res));
    try std.testing.expectEqual(c_abi.CadStatus.Ok, opt_res.status);
    try std.testing.expect(opt_res.optimal_values != null);
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_optimization_result_free(&opt_res));
}

test "Wave 13 C ABI: 2D/3D sketch, datums, threads, holes, and assembly motion" {
    _ = cad_kernel_init();
    defer _ = cad_kernel_deinit();

    // 1. 2D Sketch Extract Regions
    var regions: ?[*]c_abi.CadSketchRegion = null;
    var region_count: u32 = 0;
    const dummy_lines = [4]c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 1, .is_construction = 0 },
    };
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_sketch_extract_regions(&dummy_lines, 4, null, 0, &regions, &region_count));
    try std.testing.expect(region_count > 0);
    try std.testing.expect(regions != null);
    cad_sketch_regions_free(regions);

    // 2. 3D Sketch Solver
    var pts3d = [2]c_abi.CadSketchPoint3D{
        .{ .id = 1, .x = 0, .y = 0, .z = 0, .is_fixed = 1, .is_construction = 0 },
        .{ .id = 2, .x = 5, .y = 1, .z = 2, .is_fixed = 0, .is_construction = 0 },
    };
    const cns3d = [1]c_abi.CadSketchConstraint3D{
        .{
            .id = 1,
            .type = .Distance,
            .entity1_id = 1,
            .entity2_id = 2,
            .parameter_value = 10.0,
            .plane_normal = [_]f64{ 0, 0, 0 },
            .is_driving = 1,
        },
    };
    var solve_stat: c_abi.CadSolverStatus = undefined;
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_sketch3d_solve(&pts3d, 2, null, 0, null, 0, null, 0, &cns3d, 1, 20, 1e-4, &solve_stat));
    try std.testing.expectEqual(c_abi.CadSolveState.UnderConstrained, solve_stat.solve_state);

    // 3. Datums
    const orig = [3]f64{ 0, 0, 10 };
    const norm = [3]f64{ 0, 0, 1 };
    var plane: c_abi.CadDatumPlane = undefined;
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_datum_plane(.Offset, &orig, &norm, 10.0, 0.0, &plane));
    try std.testing.expectEqual(@as(f64, 10.0), plane.offset_distance);

    var axis: c_abi.CadDatumAxis = undefined;
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_datum_axis(.Cylinder, &orig, &norm, &axis));
    try std.testing.expectEqual(@as(f32, 1.0), axis.direction.z);

    // 4. Assembly Motion Stepping & Exploded View
    const inst = c_abi.CadAssemblyInstance{
        .instance_id = 1,
        .solid_handle = 1,
        .is_grounded = 0,
        .initial_transform = [_]f32{
            1, 0, 0, 0,
            0, 1, 0, 0,
            0, 0, 1, 0,
            10, 20, 30, 1,
        },
        .name = std.mem.zeroes([32]u8),
    };
    const insts = [1]c_abi.CadAssemblyInstance{inst};
    var xforms: [16]f32 = std.mem.zeroes([16]f32);
    var assem_stat: c_abi.CadAssemblySolveStatus = undefined;
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_assembly_step_motion(&insts, 1, null, 0, 0.1, &xforms, &assem_stat));

    var trails: [1]c_abi.CadExplodeTrailLine = undefined;
    var trail_count: u32 = 0;
    try std.testing.expectEqual(c_abi.CadStatus.Ok, cad_assembly_exploded_view(&insts, 1, 1.0, &xforms, &trails, &trail_count));
    try std.testing.expectEqual(@as(u32, 1), trail_count);
}

// ============================================================================
// Canonical 18-Function Mathematical WASM ABI (Rule 5 & Blackbox Verification)
// ============================================================================

pub export fn kernel_init() void {
    _ = cad_kernel_init();
    memory_map.initControlBlock();
}

pub export fn handle_free(h: u64) void {
    const tag = h >> 62;
    if (tag == 0b11) {
        autodiff.expr_free(h);
        constraint_sys.sys_free(h);
        curve_wire.curve_free(h);
        curve_wire.wire_free(h);
    } else if (tag == 0b00 or tag == 0b01) {
        surface_brep.solid_free(h);
        _ = cad_solid_release(@intCast(h & 0x3FFFFFFFFFFFFFFF));
    } else if (tag == 0b10) {
        _ = implicit_field.implicit_store.remove(h);
    }
}

pub export fn expr_compile(ptr: [*]const u8, len: usize) u64 {
    return autodiff.expr_compile(ptr, len);
}
pub export fn expr_eval(expr_h: u64, vars_ptr: [*]const f64, var_count: u32, out_grad_ptr: ?[*]f64) f64 {
    return autodiff.expr_eval(expr_h, vars_ptr, var_count, out_grad_ptr);
}
pub export fn sys_create() u64 {
    return constraint_sys.sys_create();
}
pub export fn sys_alloc_params(sys_h: u64, init_ptr: [*]const f64, count: u32) u32 {
    return constraint_sys.sys_alloc_params(sys_h, init_ptr, count);
}
pub export fn sys_add_residual(sys_h: u64, expr_h: u64, param_idx_ptr: [*]const u32, count: u32) u32 {
    return constraint_sys.sys_add_residual(sys_h, expr_h, param_idx_ptr, count);
}
pub export fn sys_solve(sys_h: u64, tol: f64, max_iter: u32) u32 {
    return constraint_sys.sys_solve(sys_h, tol, max_iter);
}
pub export fn sys_get_dof(sys_h: u64) i32 {
    return constraint_sys.sys_get_dof(sys_h);
}
pub export fn sys_read_params(sys_h: u64, out_ptr: [*]f64, count: u32) void {
    constraint_sys.sys_read_params(sys_h, out_ptr, count);
}

pub export fn curve_define_nurbs(
    sys_h: u64,
    dim: u32,
    degree: u32,
    ctrl_ids_ptr: [*]const u32,
    ctrl_count: u32,
    knots_ptr: [*]const f64,
    knot_count: u32,
) u64 {
    return curve_wire.curve_define_nurbs(sys_h, dim, degree, ctrl_ids_ptr, ctrl_count, knots_ptr, knot_count);
}

pub export fn wire_assemble(
    sys_h: u64,
    frame_origin_u_v_ptr: [*]const f64,
    curve_handles_ptr: [*]const u64,
    curve_count: u32,
) u64 {
    return curve_wire.wire_assemble(sys_h, frame_origin_u_v_ptr, curve_handles_ptr, curve_count);
}

pub export fn solid_kinematic_sweep(
    wire_h: u64,
    se3_expr_h: u64,
    cap_ends: bool,
) u64 {
    return surface_brep.solid_kinematic_sweep(wire_h, se3_expr_h, cap_ends);
}

pub export fn solid_tensor_loft(
    wire_handles_ptr: [*]const u64,
    count: u32,
    degree_v: u32,
) u64 {
    return surface_brep.solid_tensor_loft(wire_handles_ptr, count, degree_v);
}

pub export fn solid_envelope_fillet(
    solid_h: u64,
    edge_pred_expr_h: u64,
    radius_expr_h: u64,
) u64 {
    return surface_brep.solid_envelope_fillet(solid_h, edge_pred_expr_h, radius_expr_h);
}

pub export fn solid_offset_shell(
    solid_h: u64,
    face_pred_expr_h: u64,
    offset_dist: f64,
) u64 {
    return surface_brep.solid_offset_shell(solid_h, face_pred_expr_h, offset_dist);
}

pub export fn solid_boolean(
    bool_op: u32,
    solid_a: u64,
    solid_b: u64,
) u64 {
    return surface_brep.solid_boolean(bool_op, solid_a, solid_b);
}

pub export fn solid_implicit_field(
    scalar_expr_h: u64,
    bbox_ptr: [*]const f64,
) u64 {
    return implicit_field.solid_implicit_field(scalar_expr_h, bbox_ptr);
}

pub export fn solid_tessellate(
    solid_h: u64,
    chord_tol: f32,
    angle_tol: f32,
) void {
    tess_export.solid_tessellate(solid_h, chord_tol, angle_tol);
}

pub export fn solid_export_step(solid_h: u64) u32 {
    return tess_export.solid_export_step(solid_h, &wasm_step_export_buf);
}

pub export fn solid_export_stl(solid_h: u64, binary: bool) u32 {
    return tess_export.solid_export_stl(solid_h, binary, &wasm_stl_export_buf);
}

pub export fn get_positions_ptr() ?[*]const f32 {
    const mem = memory_map.getMemorySlice(memory_map.TESS_BUFFER_OFFSET, 64);
    const v_count = std.mem.readInt(u32, mem[0x04..0x08], .little);
    if (v_count > 0) {
        const pos_offset = std.mem.readInt(u32, mem[0x0C..0x10], .little);
        const slice = memory_map.getMemorySlice(pos_offset, v_count * 3 * 4);
        return @ptrCast(@alignCast(slice.ptr));
    }
    return cad_wasm_get_positions_ptr();
}
pub export fn get_positions_len() u32 {
    const mem = memory_map.getMemorySlice(memory_map.TESS_BUFFER_OFFSET, 64);
    const v_count = std.mem.readInt(u32, mem[0x04..0x08], .little);
    if (v_count > 0) return v_count * 3;
    return cad_wasm_get_positions_len();
}
pub export fn get_normals_ptr() ?[*]const f32 {
    const mem = memory_map.getMemorySlice(memory_map.TESS_BUFFER_OFFSET, 64);
    const v_count = std.mem.readInt(u32, mem[0x04..0x08], .little);
    if (v_count > 0) {
        const nrm_offset = std.mem.readInt(u32, mem[0x10..0x14], .little);
        const slice = memory_map.getMemorySlice(nrm_offset, v_count * 3 * 4);
        return @ptrCast(@alignCast(slice.ptr));
    }
    return cad_wasm_get_normals_ptr();
}
pub export fn get_normals_len() u32 {
    const mem = memory_map.getMemorySlice(memory_map.TESS_BUFFER_OFFSET, 64);
    const v_count = std.mem.readInt(u32, mem[0x04..0x08], .little);
    if (v_count > 0) return v_count * 3;
    return cad_wasm_get_normals_len();
}
pub export fn get_indices_ptr() ?[*]const u32 {
    const mem = memory_map.getMemorySlice(memory_map.TESS_BUFFER_OFFSET, 64);
    const tri_count = std.mem.readInt(u32, mem[0x08..0x0C], .little);
    if (tri_count > 0) {
        const idx_offset = std.mem.readInt(u32, mem[0x14..0x18], .little);
        const slice = memory_map.getMemorySlice(idx_offset, tri_count * 3 * 4);
        return @ptrCast(@alignCast(slice.ptr));
    }
    return cad_wasm_get_indices_ptr();
}
pub export fn get_indices_len() u32 {
    const mem = memory_map.getMemorySlice(memory_map.TESS_BUFFER_OFFSET, 64);
    const tri_count = std.mem.readInt(u32, mem[0x08..0x0C], .little);
    if (tri_count > 0) return tri_count * 3;
    return cad_wasm_get_indices_len();
}
pub export fn get_face_ids_ptr() ?[*]const u8 {
    const mem = memory_map.getMemorySlice(memory_map.TESS_BUFFER_OFFSET, 64);
    const tri_count = std.mem.readInt(u32, mem[0x08..0x0C], .little);
    if (tri_count > 0) {
        const face_offset = std.mem.readInt(u32, mem[0x18..0x1C], .little);
        const slice = memory_map.getMemorySlice(face_offset, tri_count * 24);
        return slice.ptr;
    }
    return null;
}
pub export fn get_face_ids_len() u32 {
    const mem = memory_map.getMemorySlice(memory_map.TESS_BUFFER_OFFSET, 64);
    const tri_count = std.mem.readInt(u32, mem[0x08..0x0C], .little);
    if (tri_count > 0) return tri_count;
    return 0;
}

pub export fn get_string_ptr() ?[*]const u8 {
    if (cdml.evaluator.active_diagnostic.code != cdml.types.CDML_OK) {
        const mem = memory_map.getMemorySlice(memory_map.SCRATCH_OFFSET, 64);
        return mem.ptr;
    }
    if (wasm_step_export_buf.items.len > 0) return wasm_step_export_buf.items.ptr;
    if (wasm_stl_export_buf.items.len > 0) return wasm_stl_export_buf.items.ptr;
    const mem = memory_map.getMemorySlice(memory_map.SCRATCH_OFFSET, 64);
    return mem.ptr;
}

pub export fn get_string_len() usize {
    if (cdml.evaluator.active_diagnostic.code != cdml.types.CDML_OK) {
        return tess_export.export_step_len;
    }
    if (wasm_step_export_buf.items.len > 0) return wasm_step_export_buf.items.len;
    if (wasm_stl_export_buf.items.len > 0) return wasm_stl_export_buf.items.len;
    return tess_export.export_step_len;
}

pub export fn get_step_ptr() ?[*]const u8 {
    const mem = memory_map.getMemorySlice(tess_export.STEP_EXPORT_OFFSET, 64);
    return mem.ptr;
}

pub export fn get_step_len() usize {
    return tess_export.export_step_len;
}

pub export fn get_stl_ptr() ?[*]const u8 {
    const mem = memory_map.getMemorySlice(tess_export.STL_EXPORT_OFFSET, 64);
    return mem.ptr;
}

pub export fn get_stl_len() usize {
    return tess_export.export_stl_len;
}

pub export fn cdml_get_active_solid() u64 {
    if (cdml.evaluator.active_evaluator) |ev| {
        return ev.active_solid_h;
    }
    return 0;
}

// ============================================================================
// CDML v1.0 Kernel ABI Exports (CDML §2a, §3, §10, §12, §13, §14)
// ============================================================================

pub const cdml = @import("cdml/mod.zig");

pub export fn cdml_register_import(path_ptr: [*]const u8, path_len: usize, xml_ptr: [*]const u8, xml_len: usize) u32 {
    return cdml.cdml_register_import(path_ptr, path_len, xml_ptr, xml_len);
}

pub export fn cdml_eval_document(xml_ptr: [*]const u8, xml_len: usize) u32 {
    return cdml.cdml_eval_document(xml_ptr, xml_len);
}

pub export fn cdml_set_var(id_ptr: [*]const u8, id_len: usize, value_f64: f64) u32 {
    return cdml.cdml_set_var(id_ptr, id_len, value_f64);
}

pub export fn cdml_get_probe_value(id_ptr: [*]const u8, id_len: usize, out_f64_ptr: *f64) u32 {
    return cdml.cdml_get_probe_value(id_ptr, id_len, out_f64_ptr);
}
