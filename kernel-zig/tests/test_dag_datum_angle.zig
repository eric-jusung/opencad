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

fn minY(handle: u64, z_lo: f64, z_hi: f64) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var best: f64 = 1e300;
    for (mesh.vertices.items) |p| {
        if (p.z < z_lo or p.z > z_hi) continue;
        best = @min(best, p.y);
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

test "dag angle datum tilts the normal toward +X" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // π/2 from +Z toward +X makes the neutral plane vertical. Pull +X skips the
    // x faces, so the y = -2 face moves out at both ends. An ignored angle keeps
    // +Z, so only the top moves, by about 1 mm.
    var datum = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    datum.feature_id = 2;
    datum.type = .DatumPlane;
    datum.params.datum_plane.type = .Angle;
    datum.params.datum_plane.normal = .{ .x = 0, .y = 0, .z = 1 };
    datum.params.datum_plane.angle_rad = std.math.pi / 2.0;

    var draft = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    draft.feature_id = 3;
    draft.type = .Draft;
    draft.parent_count = 2;
    draft.parent_ids[0] = 1;
    draft.parent_ids[1] = 2;
    draft.params.draft.draft_angle_rad = 0.1;
    draft.params.draft.pull_direction = .{ .x = 1, .y = 0, .z = 0 };

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        datum,
        draft,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 3, 2, &handle));
    const bottom = minY(handle, -1, 1);
    const top = minY(handle, 9, 11);
    try testing.expect(bottom < -2.1);
    try testing.expect(top < -2.1 and top > -2.6);
}

test "dag angle datum rejects a non-finite angle" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();

    var datum = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    datum.feature_id = 1;
    datum.type = .DatumPlane;
    datum.params.datum_plane.type = .Angle;
    datum.params.datum_plane.normal = .{ .x = 0, .y = 0, .z = 1 };
    datum.params.datum_plane.angle_rad = std.math.nan(f64);
    var nodes = [_]cad.c_abi.CadFeatureNode{datum};
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 1, 0, &handle));
}
