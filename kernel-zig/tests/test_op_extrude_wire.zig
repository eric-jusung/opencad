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

fn squareWire() [4]cad.c_abi.CadWireSegment2D {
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

test "extrude uses the wire profile and the direction" {
    var segs = squareWire();
    const wire = cad.c_abi.CadWire2D{ .segments = &segs, .segment_count = 4, .is_closed = true };
    const up = [3]f64{ 0, 0, 1 };
    var solid: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_extrude_wire(&wire, &up, 4, &solid));
    defer _ = cad.cad_solid_release(solid);

    // The stub is a 2×2×4 box and has no profile mesh.
    const mesh = cad.tess_export.getSolidMesh(solid);
    try testing.expect(mesh != null);
    const volume = mesh.?.computeEnclosedVolume();
    try testing.expect(volume > 350 and volume < 450);
    try testing.expect(axisSpan(solid, 0) > 8 or axisSpan(solid, 1) > 8);
    try testing.expectApproxEqAbs(@as(f64, 4), axisSpan(solid, 2), 1e-6);

    const side = [3]f64{ 1, 0, 0 };
    var along_x: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_extrude_wire(&wire, &side, 4, &along_x));
    defer _ = cad.cad_solid_release(along_x);
    try testing.expect(axisSpan(along_x, 1) > 8);
    try testing.expect(axisSpan(along_x, 2) > 8);
    try testing.expectApproxEqAbs(@as(f64, 4), axisSpan(along_x, 0), 1e-6);
}

test "extrude rejects a zero direction" {
    var segs = squareWire();
    const wire = cad.c_abi.CadWire2D{ .segments = &segs, .segment_count = 4, .is_closed = true };
    const zero = [3]f64{ 0, 0, 0 };
    var solid: u64 = 1;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_op_extrude_wire(&wire, &zero, 4, &solid));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_op_extrude_wire(&wire, null, 4, &solid));
}
