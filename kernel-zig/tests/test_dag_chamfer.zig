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

fn chamferNode(id: u32, parent: u32, distance: f64) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Chamfer;
    node.parent_count = 1;
    node.parent_ids[0] = parent;
    node.params.chamfer.distance = distance;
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

test "dag chamfer bevels the sharp corner" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // A 0.4 mm chamfer cuts the corner (0, -2, 0) with a flat face through (0.2, -1.8, 5).
    // A fillet of the same size would put a vertex on the arc, nearer the corner.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        chamferNode(2, 1, 0.4),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    const volume = cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
    try testing.expect(volume > 25 and volume < 39);
    try testing.expect(nearest(handle, 0, -2, 0) > 0.05);
    try testing.expect(nearest(handle, 0.2, -1.8, 5) < 0.02);
    try testing.expect(nearest(handle, 0.117157, -1.882843, 5) > 0.08);

    var wider = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(3),
        chamferNode(4, 3, 0.2),
    };
    var small: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&wider, 2, 1, &small));
    const small_volume = cad.tess_export.getSolidMesh(small).?.computeEnclosedVolume();
    try testing.expect(small_volume > volume);
    try testing.expect(small_volume < 39.5);
}

test "dag chamfer rejects a distance that consumes the solid" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        chamferNode(2, 1, 0),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));

    nodes[1].params.chamfer.distance = 2;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
}

test "dag chamfer bevels only the vertical edge at the min corner" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The bevel midpoint is a vertex. The opposite corner (2, 0, 0) stays.
    // Chamfering every edge moves that opposite corner too.
    var edge = chamferNode(2, 1, 0.4);
    edge.target_topo_count = 1;
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        edge,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expect(nearest(handle, 2, 0, 0) < 0.02);
    try testing.expect(nearest(handle, 0.2, -1.8, 5) < 0.02);
}

test "dag chamfer follows the first target edge id" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // A non-zero id bevels (2, 0). The min corner stays, and the bevel
    // midpoint is (1.8, -0.2, 5). A zero id still bevels (0, -2).
    var edge = chamferNode(2, 1, 0.4);
    edge.target_topo_count = 1;
    edge.target_topo_ids[0] = .{ .raw = 1 };
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        edge,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expect(nearest(handle, 0, -2, 0) < 0.02);
    try testing.expect(nearest(handle, 1.8, -0.2, 5) < 0.02);
}
