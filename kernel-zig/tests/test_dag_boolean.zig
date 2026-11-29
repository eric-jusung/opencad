const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const Span = struct { lo: f64, hi: f64 };

fn extrudeNode(id: u32, distance: f64, symmetric: u8) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Extrude;
    node.params.extrude = .{
        .distance = distance,
        .direction = .{ .x = 0, .y = 0, .z = 1 },
        .symmetric = symmetric,
    };
    return node;
}

fn booleanNode(id: u32, kind: cad.c_abi.CadFeatureType, parent: u32, tool: u32) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = kind;
    node.parent_count = 1;
    node.parent_ids[0] = parent;
    node.params.boolean_op = .{ .tool_feature_id = tool };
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

test "dag union combines two overlapping extrudes" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // A bar from z = 0 to 10, and the same bar centered so it runs from z = -5 to 5.
    // Their union reaches both ends. The old boolean node left the second bar alone.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1, 10, 0),
        extrudeNode(2, 10, 1),
        booleanNode(3, .BooleanUnion, 1, 2),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 3, 2, &handle));
    try testing.expect(cad.tess_export.getSolidMesh(handle) != null);
    const volume = cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
    const z = zSpan(handle);
    try testing.expect(volume > 55 and volume < 90);
    try testing.expect(z.lo < -4);
    try testing.expect(z.hi > 9);
}

test "dag cut removes the overlapping half" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1, 10, 0),
        extrudeNode(2, 10, 1),
        booleanNode(3, .BooleanCut, 1, 2),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 3, 2, &handle));
    const volume = cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
    const z = zSpan(handle);
    try testing.expect(volume > 15 and volume < 35);
    try testing.expect(z.lo > -1);
    try testing.expect(z.hi > 9);
}

test "dag boolean rejects a missing tool" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1, 10, 0),
        booleanNode(3, .BooleanUnion, 1, 99),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
}
