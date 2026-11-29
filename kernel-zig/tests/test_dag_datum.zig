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

fn datumNode(id: u32, offset: f64) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .DatumPlane;
    node.params.datum_plane.normal = .{ .x = 0, .y = 0, .z = 1 };
    node.params.datum_plane.offset_distance = offset;
    return node;
}

fn draftOnDatum(id: u32, solid: u32, datum: u32) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Draft;
    node.parent_count = 2;
    node.parent_ids[0] = solid;
    node.parent_ids[1] = datum;
    node.params.draft.draft_angle_rad = 0.1;
    node.params.draft.pull_direction = .{ .x = 0, .y = 0, .z = 1 };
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

fn maxX(handle: u64, z_lo: f64, z_hi: f64) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var best: f64 = -1e300;
    for (mesh.vertices.items) |p| {
        if (p.z < z_lo or p.z > z_hi) continue;
        best = @max(best, p.x);
    }
    return best;
}

test "dag draft uses a datum plane as its neutral plane" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // Offset 5 puts the datum at z = 5. The bottom moves in and the top moves out.
    // A draft that ignored the datum would keep the bottom at x = 2 and push the top to x = 3.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        datumNode(2, 5),
        draftOnDatum(3, 1, 2),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 3, 2, &handle));
    const bottom = maxX(handle, -1, 1);
    const top = maxX(handle, 9, 11);
    try testing.expect(bottom > 1.3 and bottom < 1.7);
    try testing.expect(top > 2.3 and top < 2.7);
}

test "dag draft rejects a missing datum plane" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        draftOnDatum(3, 1, 2),
    };
    nodes[1].parent_count = 1;
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));

    var zero = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        datumNode(2, 5),
    };
    zero[1].params.datum_plane.normal = .{ .x = 0, .y = 0, .z = 0 };
    var ignored: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&zero, 2, 1, &ignored));
}
