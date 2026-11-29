const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

fn extrudeNode(distance: f64, direction: cad.c_abi.CadVec3, symmetric: u8) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = 1;
    node.type = .Extrude;
    node.params.extrude = .{
        .distance = distance,
        .direction = direction,
        .symmetric = symmetric,
    };
    return node;
}

fn axisSpan(handle: u64, axis: u8) struct { lo: f64, hi: f64 } {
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
    return .{ .lo = lo, .hi = hi };
}

test "dag extrude follows the feature direction" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();

    var along_x = [_]cad.c_abi.CadFeatureNode{extrudeNode(10, .{ .x = 1, .y = 0, .z = 0 }, 0)};
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&along_x, 1, 0, &handle));
    defer _ = cad.cad_solid_release(handle);

    // The old extrude was a 2×2×10 box along Z, so x spanned 2 and z spanned 10.
    const x = axisSpan(handle, 0);
    const z = axisSpan(handle, 2);
    try testing.expectApproxEqAbs(@as(f64, 10), x.hi - x.lo, 1e-6);
    try testing.expectApproxEqAbs(@as(f64, 2), z.hi - z.lo, 1e-6);

    var symmetric = [_]cad.c_abi.CadFeatureNode{extrudeNode(10, .{ .x = 1, .y = 0, .z = 0 }, 1)};
    symmetric[0].feature_id = 2;
    var centered: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&symmetric, 1, 0, &centered));
    defer _ = cad.cad_solid_release(centered);
    const sx = axisSpan(centered, 0);
    try testing.expect(sx.lo < -4 and sx.hi > 4);
    try testing.expectApproxEqAbs(@as(f64, 10), sx.hi - sx.lo, 1e-6);
}
