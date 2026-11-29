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

fn axisMin(handle: u64, axis: u8) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var lo: f64 = 1e300;
    for (mesh.vertices.items) |p| {
        const v = switch (axis) {
            0 => p.x,
            1 => p.y,
            else => p.z,
        };
        lo = @min(lo, v);
    }
    return lo;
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

test "dag extrude add uses a sketch on a later parent" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The solid parent is first. The 6 mm sketch is second. Adding that square
    // encloses 360 mm³. Adding the fixed 2 mm square stays near 40 mm³.
    var bar = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    bar.feature_id = 1;
    bar.type = .Extrude;
    bar.params.extrude = .{
        .distance = 10,
        .direction = .{ .x = 0, .y = 0, .z = 1 },
        .symmetric = 0,
    };
    var added = extrudeOf(3, 1, 10);
    added.bool_mode = .Add;
    added.parent_count = 2;
    added.parent_ids[1] = 2;
    var nodes = [_]cad.c_abi.CadFeatureNode{
        bar,
        sketchNode(2, 6),
        added,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 3, 2, &handle));
    const vol = cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
    try testing.expect(vol > 300);
    try testing.expect(span(handle, 0) > 5);
}

test "dag extrude places a sketch at its direction origin" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // Direction (0, 4) is the profile origin. Along +Z, profile y becomes world x,
    // so the square starts at x = 4. A sketch that ignores the direction starts at x = 0.
    var sketch = sketchNode(1, 2);
    sketch.params.extrude.direction = .{ .x = 0, .y = 4, .z = 0 };
    var nodes = [_]cad.c_abi.CadFeatureNode{
        sketch,
        extrudeOf(2, 1, 10),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expectApproxEqAbs(@as(f64, 4), axisMin(handle, 0), 1e-6);
    try testing.expectApproxEqAbs(@as(f64, 2), span(handle, 0), 1e-6);
}

test "dag sketch rejects a non-positive side" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();

    var nodes = [_]cad.c_abi.CadFeatureNode{sketchNode(1, 0)};
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 1, 0, &handle));
    try testing.expectEqual(@as(u64, 0), handle);
}
