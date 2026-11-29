const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const Span = struct { lo: f64, hi: f64 };

fn revolveNode(angle: f64, origin: cad.c_abi.CadVec3, direction: cad.c_abi.CadVec3) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = 1;
    node.type = .Revolve;
    node.params.revolve = .{
        .angle_rad = angle,
        .axis_origin = origin,
        .axis_direction = direction,
    };
    return node;
}

fn axisSpan(handle: u64, axis: u8) Span {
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

fn maxRadial(handle: u64) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var radial: f64 = 0;
    for (mesh.vertices.items) |p| radial = @max(radial, @sqrt(p.x * p.x + p.y * p.y));
    return radial;
}

test "dag revolve follows the axis and the angle" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();

    var full = [_]cad.c_abi.CadFeatureNode{
        revolveNode(std.math.tau, .{ .x = 0, .y = 0, .z = 10 }, .{ .x = 0, .y = 0, .z = 1 }),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&full, 1, 0, &handle));
    defer _ = cad.cad_solid_release(handle);

    // The old revolve was a radius-1, height-2 cylinder and had no revolved mesh.
    try testing.expect(cad.tess_export.getSolidMesh(handle) != null);
    try testing.expect(maxRadial(handle) > 7);
    const z = axisSpan(handle, 2);
    try testing.expect(z.lo > 7 and z.hi < 13);
    try testing.expectApproxEqAbs(@as(f64, 4), z.hi - z.lo, 1e-6);
    const volume = cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
    try testing.expect(volume > 400 and volume < 560);

    var side = [_]cad.c_abi.CadFeatureNode{
        revolveNode(std.math.tau, .{ .x = 0, .y = 0, .z = 0 }, .{ .x = 1, .y = 0, .z = 0 }),
    };
    side[0].feature_id = 2;
    var along_x: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&side, 1, 0, &along_x));
    defer _ = cad.cad_solid_release(along_x);
    const x = axisSpan(along_x, 0);
    const y = axisSpan(along_x, 1);
    try testing.expectApproxEqAbs(@as(f64, 4), x.hi - x.lo, 1e-6);
    try testing.expect(y.hi - y.lo > 14);

    var half = [_]cad.c_abi.CadFeatureNode{
        revolveNode(std.math.pi, .{ .x = 0, .y = 0, .z = 0 }, .{ .x = 0, .y = 0, .z = 1 }),
    };
    half[0].feature_id = 3;
    var partial: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&half, 1, 0, &partial));
    defer _ = cad.cad_solid_release(partial);
    const hx = axisSpan(partial, 0);
    try testing.expect(hx.hi > 7);
    try testing.expect(hx.lo > -1);
}

test "dag revolve rejects a zero axis" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    var node = [_]cad.c_abi.CadFeatureNode{
        revolveNode(std.math.tau, .{ .x = 0, .y = 0, .z = 0 }, .{ .x = 0, .y = 0, .z = 0 }),
    };
    var handle: u64 = 1;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&node, 1, 0, &handle));
}
