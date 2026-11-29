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

fn extrudeOf(id: u32, parent: u32, depth: f64) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Extrude;
    node.parent_count = 1;
    node.parent_ids[0] = parent;
    node.params.extrude = .{
        .distance = depth,
        .direction = .{ .x = 0, .y = 0, .z = 1 },
        .symmetric = 0,
    };
    return node;
}

fn span(handle: u64, axis: u8) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var lo: f64 = 1e300;
    var hi: f64 = -1e300;
    for (mesh.vertices.items) |p| {
        const v = switch (axis) {
            0 => p.x,
            1 => p.y,
            else => p.z,
        };
        lo = @min(lo, v);
        hi = @max(hi, v);
    }
    return hi - lo;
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

test "dag extrude uses the parent sketch square" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // A 6 mm square extruded 10 mm encloses 360 mm³. The fixed 2 mm square stays at 40 mm³.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        sketchNode(1, 6),
        extrudeOf(2, 1, 10),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    const vol = cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
    try testing.expectApproxEqAbs(@as(f64, 360), vol, 1e-6);
    try testing.expectApproxEqAbs(@as(f64, 6), span(handle, 0), 1e-6);
    try testing.expectApproxEqAbs(@as(f64, 6), span(handle, 1), 1e-6);
    try testing.expectApproxEqAbs(@as(f64, 10), span(handle, 2), 1e-6);
}

test "dag sketch rejects a non-positive side" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();

    var nodes = [_]cad.c_abi.CadFeatureNode{sketchNode(1, 0)};
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 1, 0, &handle));
    try testing.expectEqual(@as(u64, 0), handle);
}
