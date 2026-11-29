const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const Span = struct { lo: f64, hi: f64 };

fn extrudeNode(id: u32) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Extrude;
    node.params.extrude = .{
        .distance = 10,
        .direction = .{ .x = 0, .y = 0, .z = 1 },
        .symmetric = 0,
    };
    return node;
}

fn splitNode(id: u32, parent: u32, origin_z: f32, normal_z: f32) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .SplitBody;
    node.parent_count = 1;
    node.parent_ids[0] = parent;
    node.params.split_body = .{
        .plane_origin = .{ .x = 0, .y = 0, .z = origin_z },
        .plane_normal = .{ .x = 0, .y = 0, .z = normal_z },
    };
    return node;
}

fn zSpan(handle: u64) Span {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var lo: f64 = 1e300;
    var hi: f64 = -1e300;
    for (mesh.vertices.items) |p| {
        lo = @min(lo, p.z);
        hi = @max(hi, p.z);
    }
    return Span{ .lo = lo, .hi = hi };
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

test "dag split keeps the positive half of the parent" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The bar runs from z = 0 to 10. A plane at z = 5 with +Z keeps z = 5 to 10.
    // The old split node left that whole bar in place.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        splitNode(2, 1, 5, 1),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expect(cad.tess_export.getSolidMesh(handle) != null);
    const volume = cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
    try testing.expect(volume > 15 and volume < 25);
    const z = zSpan(handle);
    try testing.expect(z.lo > 4);
    try testing.expect(z.hi > 9);
}

test "dag split above the solid keeps nothing" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        splitNode(2, 1, 100, 1),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    const volume = cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
    try testing.expect(volume < 1);
}

test "dag split rejects a zero normal" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        splitNode(2, 1, 5, 0),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
}
