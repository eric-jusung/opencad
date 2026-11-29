const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

fn line(start: [2]f64, end: [2]f64) cad.c_abi.CadWireSegment2D {
    return .{
        .type = .Line,
        .start = start,
        .end = end,
        .center = .{ 0, 0 },
        .radius = 0,
        .start_angle_rad = 0,
        .end_angle_rad = 0,
        .is_counter_clockwise = false,
        .degree = 1,
        .control_point_count = 0,
        .control_points_xy = null,
        .weights = null,
        .knots = null,
    };
}

fn square() [4]cad.c_abi.CadWireSegment2D {
    return .{
        line(.{ 0, 0 }, .{ 10, 0 }),
        line(.{ 10, 0 }, .{ 10, 10 }),
        line(.{ 10, 10 }, .{ 0, 10 }),
        line(.{ 0, 10 }, .{ 0, 0 }),
    };
}

fn axisSpan(handle: u64, axis: u8) f64 {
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

test "sweep carries the profile along the path" {
    var segs = square();
    const profile = cad.c_abi.CadWire2D{ .segments = &segs, .segment_count = 4, .is_closed = true };
    const up_path = [_]f64{ 0, 0, 0, 0, 0, 10, 0, 0, 20 };
    const up = cad.c_abi.CadWire3D{ .points_xyz = &up_path, .point_count = 3, .is_closed = false };
    var solid: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_sweep_wire(&profile, &up, &solid));
    defer _ = cad.cad_solid_release(solid);

    // The stub is a 1×1×5 box and has no swept mesh.
    const mesh = cad.tess_export.getSolidMesh(solid);
    try testing.expect(mesh != null);
    const volume = mesh.?.computeEnclosedVolume();
    try testing.expect(volume > 1800 and volume < 2200);
    try testing.expectApproxEqAbs(@as(f64, 20), axisSpan(solid, 2), 1e-6);
    try testing.expect(axisSpan(solid, 0) > 8 or axisSpan(solid, 1) > 8);

    const side_path = [_]f64{ 0, 0, 0, 15, 0, 0, 30, 0, 0 };
    const side = cad.c_abi.CadWire3D{ .points_xyz = &side_path, .point_count = 3, .is_closed = false };
    var along_x: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_sweep_wire(&profile, &side, &along_x));
    defer _ = cad.cad_solid_release(along_x);
    try testing.expectApproxEqAbs(@as(f64, 30), axisSpan(along_x, 0), 1e-6);
    try testing.expect(axisSpan(along_x, 1) > 8 or axisSpan(along_x, 2) > 8);
}

test "sweep rejects a short path" {
    var segs = square();
    const profile = cad.c_abi.CadWire2D{ .segments = &segs, .segment_count = 4, .is_closed = true };
    const one = [_]f64{ 0, 0, 0 };
    const path = cad.c_abi.CadWire3D{ .points_xyz = &one, .point_count = 1, .is_closed = false };
    var solid: u64 = 1;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_op_sweep_wire(&profile, &path, &solid));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_op_sweep_wire(null, &path, &solid));
}
