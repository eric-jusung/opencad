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

fn maxX(handle: u64, z_lo: f64, z_hi: f64) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var best: f64 = -1e300;
    for (mesh.vertices.items) |p| {
        if (p.z < z_lo or p.z > z_hi) continue;
        best = @max(best, p.x);
    }
    return best;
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

test "dag tangent datum sits on the parent's far face" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The bar runs z = 0..10, so the tangent plane is z = 10. A 0.1 rad draft
    // leaves the top near x = 2 and pulls the bottom in to about x = 1. An
    // origin at z = 0 leaves the bottom at x = 2 and pushes the top to about x = 3.
    var datum = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    datum.feature_id = 2;
    datum.type = .DatumPlane;
    datum.params.datum_plane.type = .Tangent;
    datum.params.datum_plane.normal = .{ .x = 0, .y = 0, .z = 1 };
    datum.parent_count = 1;
    datum.parent_ids[0] = 1;

    var draft = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    draft.feature_id = 3;
    draft.type = .Draft;
    draft.parent_count = 2;
    draft.parent_ids[0] = 1;
    draft.parent_ids[1] = 2;
    draft.params.draft.draft_angle_rad = 0.1;
    draft.params.draft.pull_direction = .{ .x = 0, .y = 0, .z = 1 };

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        datum,
        draft,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 3, 2, &handle));
    const bottom = maxX(handle, -1, 1);
    const top = maxX(handle, 9, 11);
    try testing.expect(bottom > 0.8 and bottom < 1.3);
    try testing.expect(top > 1.8 and top < 2.3);
}

test "dag tangent datum rejects a missing parent" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();

    var datum = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    datum.feature_id = 1;
    datum.type = .DatumPlane;
    datum.params.datum_plane.type = .Tangent;
    datum.params.datum_plane.normal = .{ .x = 0, .y = 0, .z = 1 };
    var nodes = [_]cad.c_abi.CadFeatureNode{datum};
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 1, 0, &handle));
}
