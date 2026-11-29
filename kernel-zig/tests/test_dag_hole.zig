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

fn holeNode(id: u32, parent: u32, x: f32, y: f32, diameter: f64) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .HoleWizard;
    node.parent_count = 1;
    node.parent_ids[0] = parent;
    node.params.hole_wizard = .{
        .hole_type = .Simple,
        .diameter = diameter,
        .depth = 10,
        .cbore_diameter = 0,
        .cbore_depth = 0,
        .csink_diameter = 0,
        .csink_angle_deg = 0,
        .thread_pitch = 0,
        .is_through = 0,
        .position = .{ .x = x, .y = y, .z = 0 },
        .normal = .{ .x = 0, .y = 0, .z = 1 },
    };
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

fn volumeOf(handle: u64) f64 {
    return cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
}

test "dag hole cuts the parent at the feature position" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The 2×2×10 bar is 40 mm³. A 1 mm hole through its center removes about 8 mm³.
    // The old hole node left the bar unchanged.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        holeNode(2, 1, 1, -1, 1),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    const volume = volumeOf(handle);
    try testing.expect(volume > 28 and volume < 36);
}

test "dag hole outside the parent removes nothing" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        holeNode(2, 1, 50, 50, 1),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expect(volumeOf(handle) > 39);
}

test "dag hole rejects a zero diameter" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        holeNode(2, 1, 1, -1, 0),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
}
