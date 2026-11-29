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

fn draftNode(id: u32, parent: u32, angle: f64) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Draft;
    node.parent_count = 1;
    node.parent_ids[0] = parent;
    node.params.draft.draft_angle_rad = angle;
    node.params.draft.pull_direction = .{ .x = 0, .y = 0, .z = 1 };
    node.params.draft.neutral_plane_point = .{ .x = 0, .y = 0, .z = 0 };
    node.params.draft.neutral_plane_normal = .{ .x = 0, .y = 0, .z = 1 };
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

fn maxY(handle: u64, z_lo: f64, z_hi: f64) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var best: f64 = -1e300;
    for (mesh.vertices.items) |p| {
        if (p.z < z_lo or p.z > z_hi) continue;
        best = @max(best, p.y);
    }
    return best;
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

test "dag draft tilts the sides about the neutral plane" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The upright bar spans x = 0 to 2 at every height. A draft of 0.1 rad
    // about z = 0 leaves the bottom and pushes the top outward.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        draftNode(2, 1, 0.1),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    const top = maxX(handle, 9, 11);
    const bottom = maxX(handle, -1, 1);
    const volume = cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
    try testing.expect(top > 2.5);
    try testing.expect(bottom < 2.2);
    try testing.expect(volume > 70 and volume < 120);

    var steeper = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(3),
        draftNode(4, 3, 0.2),
    };
    var wide: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&steeper, 2, 1, &wide));
    try testing.expect(maxX(wide, 9, 11) > top);
}

test "dag draft rejects a zero angle" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        draftNode(2, 1, 0),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));

    nodes[1].params.draft.draft_angle_rad = 0.1;
    nodes[1].params.draft.pull_direction = .{ .x = 0, .y = 0, .z = 0 };
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
}

test "dag draft tilts only the face nearest +Y" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // One face moves the y = 0 side past y = 0.5 and leaves x at 2.
    // Drafting every side pushes the top to about x = 3.
    var face = draftNode(2, 1, 0.1);
    face.params.draft.draft_face_count = 1;
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        face,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expect(maxY(handle, 9, 11) > 0.5);
    try testing.expect(maxX(handle, 9, 11) < 2.2);
}

test "dag draft follows the first face id" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // A non-zero id tilts the y = -2 face past y = -2.5 and leaves x and max y.
    // A zero id tilts y = 0 past y = 0.5 and leaves y = -2.
    var face = draftNode(2, 1, 0.1);
    face.params.draft.draft_face_count = 1;
    face.params.draft.draft_face_ids[0] = .{ .raw = 1 };
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        face,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expect(minY(handle, 9, 11) < -2.5);
    try testing.expect(maxY(handle, 9, 11) < 0.2);
    try testing.expect(maxX(handle, 9, 11) < 2.2);
}
