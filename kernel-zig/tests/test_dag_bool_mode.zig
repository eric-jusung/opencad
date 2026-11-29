const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const Span = struct { lo: f64, hi: f64 };

fn bar(id: u32, distance: f64, symmetric: u8) cad.c_abi.CadFeatureNode {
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

fn alongX(id: u32, parent: u32, mode: cad.c_abi.CadBoolMode) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Extrude;
    node.bool_mode = mode;
    node.parent_count = 1;
    node.parent_ids[0] = parent;
    node.params.extrude = .{
        .distance = 10,
        .direction = .{ .x = 1, .y = 0, .z = 0 },
        .symmetric = 0,
    };
    return node;
}

fn span(handle: u64, axis: u8) Span {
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
    return Span{ .lo = lo, .hi = hi };
}

fn volume(handle: u64) f64 {
    return cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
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

test "dag extrude add unions with the parent" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The parent stands on z. The added bar runs along x. Replacing the parent
    // would leave a solid only 2 mm tall.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        bar(1, 10, 0),
        alongX(2, 1, .Add),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    const x = span(handle, 0);
    const z = span(handle, 2);
    try testing.expect(x.hi - x.lo > 8);
    try testing.expect(z.hi - z.lo > 8);
    const vol = volume(handle);
    try testing.expect(vol > 55 and vol < 90);

    var fresh = [_]cad.c_abi.CadFeatureNode{
        bar(3, 10, 0),
        alongX(4, 3, .NewBody),
    };
    var replaced: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&fresh, 2, 1, &replaced));
    const rz = span(replaced, 2);
    try testing.expect(rz.hi - rz.lo < 3);
}

test "dag extrude cut subtracts from the parent" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var tool = bar(2, 10, 1);
    tool.bool_mode = .Cut;
    tool.parent_count = 1;
    tool.parent_ids[0] = 1;
    var nodes = [_]cad.c_abi.CadFeatureNode{
        bar(1, 10, 0),
        tool,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    const z = span(handle, 2);
    const vol = volume(handle);
    try testing.expect(vol > 15 and vol < 35);
    try testing.expect(z.lo > -1 and z.hi > 9);

    var meet_tool = bar(4, 10, 1);
    meet_tool.bool_mode = .Intersect;
    meet_tool.parent_count = 1;
    meet_tool.parent_ids[0] = 3;
    var meet = [_]cad.c_abi.CadFeatureNode{
        bar(3, 10, 0),
        meet_tool,
    };
    var shared: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&meet, 2, 1, &shared));
    const mz = span(shared, 2);
    const mvol = volume(shared);
    try testing.expect(mvol > 15 and mvol < 30);
    try testing.expect(mz.lo > -1 and mz.hi < 6);

    var missing = [_]cad.c_abi.CadFeatureNode{alongX(5, 1, .Add)};
    missing[0].parent_count = 0;
    var ignored: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&missing, 1, 0, &ignored));
}
