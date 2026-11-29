const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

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

fn filletNode(id: u32, parent: u32, radius: f64) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Fillet;
    node.parent_count = 1;
    node.parent_ids[0] = parent;
    node.params.fillet.radius = radius;
    return node;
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

fn nearest(handle: u64, x: f64, y: f64, z: f64) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    const target = cad.surface_brep.Vec3d.init(x, y, z);
    var best: f64 = 1e300;
    for (mesh.vertices.items) |p| best = @min(best, p.dist(target));
    return best;
}

test "dag fillet rounds the sharp corner" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The 2×2×10 bar has a sharp corner at (0, -2, 0). A 0.4 mm fillet
    // pulls that corner in and removes less material than leaving it square.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        filletNode(2, 1, 0.4),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    const volume = cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
    try testing.expect(volume > 25 and volume < 39);
    try testing.expect(nearest(handle, 0, -2, 0) > 0.05);
    try testing.expect(nearest(handle, 0.117157, -1.882843, 5) < 0.08);

    var wider = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(3),
        filletNode(4, 3, 0.2),
    };
    var small: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&wider, 2, 1, &small));
    const small_volume = cad.tess_export.getSolidMesh(small).?.computeEnclosedVolume();
    try testing.expect(small_volume > volume);
    try testing.expect(small_volume < 39.5);
}

test "dag fillet rejects a radius that consumes the solid" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        filletNode(2, 1, 0),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));

    nodes[1].params.fillet.radius = 2;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
}

test "dag fillet rounds only the vertical edge at the min corner" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The edge at (0, -2) moves. The opposite corner (2, 0, 0) stays.
    // Filleting every edge moves that opposite corner too.
    var edge = filletNode(2, 1, 0.4);
    edge.target_topo_count = 1;
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        edge,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expect(nearest(handle, 0, -2, 0) > 0.05);
    try testing.expect(nearest(handle, 2, 0, 0) < 0.02);
}

test "dag fillet follows the first target edge id" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // A non-zero id rounds (2, 0). The min corner stays.
    // A zero id still rounds (0, -2) and leaves (2, 0, 0).
    var edge = filletNode(2, 1, 0.4);
    edge.target_topo_count = 1;
    edge.target_topo_ids[0] = .{ .raw = 1 };
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        edge,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expect(nearest(handle, 0, -2, 0) < 0.02);
    try testing.expect(nearest(handle, 2, 0, 0) > 0.05);
}
