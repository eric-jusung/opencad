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

fn threadNode(id: u32, parent: u32, x: f32, y: f32, modeled: u8) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Thread;
    node.parent_count = 1;
    node.parent_ids[0] = parent;
    node.params.thread = .{
        .standard = .MetricCoarse,
        .nominal_diameter = 1,
        .pitch = 2,
        .length = 8,
        .is_modeled = modeled,
        .is_internal = 1,
        .axis_origin = .{ .x = x, .y = y, .z = 1 },
        .axis_direction = .{ .x = 0, .y = 0, .z = 1 },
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

test "dag thread cuts a helical groove from the parent" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The bar is 40 mm³. A modeled thread about its center removes material.
    // The old thread node left the bar unchanged.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        threadNode(2, 1, 1, -1, 1),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    const volume = volumeOf(handle);
    try testing.expect(volume > 30 and volume < 39);
}

test "dag thread outside the parent removes nothing" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        threadNode(2, 1, 50, 50, 1),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expect(volumeOf(handle) > 39);
}

test "dag thread rejects a zero pitch when modeled" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        threadNode(2, 1, 1, -1, 1),
    };
    nodes[1].params.thread.pitch = 0;
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
}
