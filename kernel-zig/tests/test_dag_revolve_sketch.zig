const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

fn sketchNode(id: u32, side: f64) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Sketch;
    node.params.extrude.distance = side;
    return node;
}

fn revolveOf(id: u32, parent: u32) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Revolve;
    node.parent_count = 1;
    node.parent_ids[0] = parent;
    node.params.revolve.angle_rad = std.math.tau;
    node.params.revolve.axis_direction = .{ .x = 0, .y = 0, .z = 1 };
    return node;
}

fn zSpan(handle: u64) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var lo: f64 = 1e300;
    var hi: f64 = -1e300;
    for (mesh.vertices.items) |p| {
        lo = @min(lo, p.z);
        hi = @max(hi, p.z);
    }
    return hi - lo;
}

fn maxRadial(handle: u64) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var radial: f64 = 0;
    for (mesh.vertices.items) |p| radial = @max(radial, @sqrt(p.x * p.x + p.y * p.y));
    return radial;
}

fn releaseBrepSolids() void {
    var keys: [16]u64 = undefined;
    var n: usize = 0;
    var it = cad.surface_brep.solid_brep_store.keyIterator();
    while (it.next()) |key| {
        if (n == keys.len) break;
        keys[n] = key.*;
        n += 1;
    }
    for (keys[0..n]) |handle| _ = cad.cad_solid_release(handle);
}

test "dag revolve uses the parent sketch square" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // Profile x is radius and y is height. A 6 mm square is a cylinder 6 mm tall
    // inside radius 6. The fixed annulus is 4 mm tall and reaches radius 8.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        sketchNode(1, 6),
        revolveOf(2, 1),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expectApproxEqAbs(@as(f64, 6), zSpan(handle), 1e-6);
    const radial = maxRadial(handle);
    try testing.expect(radial > 5 and radial < 7);
}

fn zBounds(handle: u64) struct { lo: f64, hi: f64 } {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var lo: f64 = 1e300;
    var hi: f64 = -1e300;
    for (mesh.vertices.items) |p| {
        lo = @min(lo, p.z);
        hi = @max(hi, p.z);
    }
    return .{ .lo = lo, .hi = hi };
}

test "dag revolve uses a sketch when the axis is a datum" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The datum stands at z = 10. The 6 mm square then runs from z = 10 to 16
    // inside radius 6. The annulus on that datum runs from z = 8 to 12 and reaches radius 8.
    var datum = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    datum.feature_id = 1;
    datum.type = .DatumAxis;
    datum.params.datum_axis.point = .{ .x = 0, .y = 0, .z = 10 };
    datum.params.datum_axis.direction = .{ .x = 0, .y = 0, .z = 1 };

    var revolve = revolveOf(3, 1);
    revolve.params.revolve.axis_direction = .{ .x = 0, .y = 0, .z = 0 };
    revolve.parent_count = 2;
    revolve.parent_ids[1] = 2;

    var nodes = [_]cad.c_abi.CadFeatureNode{
        datum,
        sketchNode(2, 6),
        revolve,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 3, 2, &handle));
    const z = zBounds(handle);
    try testing.expect(z.lo > 9 and z.lo < 11);
    try testing.expect(z.hi > 15 and z.hi < 17);
    const radial = maxRadial(handle);
    try testing.expect(radial > 5 and radial < 7);
}
