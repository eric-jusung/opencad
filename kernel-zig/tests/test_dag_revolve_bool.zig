const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const Span = struct { lo: f64, hi: f64 };

fn bar(id: u32) cad.c_abi.CadFeatureNode {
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

fn revolve(id: u32, parent: u32, mode: cad.c_abi.CadBoolMode) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Revolve;
    node.bool_mode = mode;
    node.parent_count = 1;
    node.parent_ids[0] = parent;
    node.params.revolve.angle_rad = std.math.tau;
    node.params.revolve.axis_direction = .{ .x = 0, .y = 0, .z = 1 };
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

test "dag revolve add unions with the parent" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The tube sits on z = -2..2. The parent stands to z = 10.
    // Replacing the parent would leave only the tube, whose top is near z = 2.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        bar(1),
        revolve(2, 1, .Add),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    const z = zSpan(handle);
    try testing.expect(z.lo < -1 and z.hi > 9);
    try testing.expect(volume(handle) > 400);

    var fresh = [_]cad.c_abi.CadFeatureNode{
        bar(3),
        revolve(4, 3, .NewBody),
    };
    var replaced: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&fresh, 2, 1, &replaced));
    try testing.expect(zSpan(replaced).hi < 3);
}

test "dag revolve cut and intersect use the parent" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        bar(1),
        revolve(2, 1, .Cut),
    };
    var cut: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &cut));
    const cz = zSpan(cut);
    const cvol = volume(cut);
    try testing.expect(cvol > 30 and cvol < 55);
    try testing.expect(cz.lo > -1 and cz.hi > 9);

    var meet = [_]cad.c_abi.CadFeatureNode{
        bar(3),
        revolve(4, 3, .Intersect),
    };
    var shared: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&meet, 2, 1, &shared));
    // The tube's hole is not a void to the mesh boolean, so the overlap is the bar.
    // An empty overlap would also pass. The replaced tube is about 484 mm³.
    try testing.expect(volume(shared) < 100);

    var missing = [_]cad.c_abi.CadFeatureNode{revolve(5, 1, .Add)};
    missing[0].parent_count = 0;
    var ignored: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&missing, 1, 0, &ignored));
}
