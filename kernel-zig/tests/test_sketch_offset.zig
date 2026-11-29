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

test "offset wire moves a segment to the left of its direction" {
    var seg = line(.{ 0, 0 }, .{ 10, 0 });
    const wire = cad.c_abi.CadWire2D{
        .segments = @ptrCast(&seg),
        .segment_count = 1,
        .is_closed = false,
    };
    var out = cad.c_abi.CadWire2D{
        .segments = null,
        .segment_count = 0,
        .is_closed = false,
    };
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_offset_wire(&wire, 2, &out));
    defer cad.cad_sketch_offset_free(&out);

    // The stub leaves the output empty.
    try testing.expectEqual(@as(u32, 1), out.segment_count);
    const moved = out.segments.?[0];
    try testing.expectApproxEqAbs(@as(f64, 0), moved.start[0], 1e-9);
    try testing.expectApproxEqAbs(@as(f64, 2), moved.start[1], 1e-9);
    try testing.expectApproxEqAbs(@as(f64, 10), moved.end[0], 1e-9);
    try testing.expectApproxEqAbs(@as(f64, 2), moved.end[1], 1e-9);

    var square = [_]cad.c_abi.CadWireSegment2D{
        line(.{ 0, 0 }, .{ 10, 0 }),
        line(.{ 10, 0 }, .{ 10, 10 }),
        line(.{ 10, 10 }, .{ 0, 10 }),
        line(.{ 0, 10 }, .{ 0, 0 }),
    };
    const loop = cad.c_abi.CadWire2D{
        .segments = &square,
        .segment_count = 4,
        .is_closed = true,
    };
    var inset = cad.c_abi.CadWire2D{ .segments = null, .segment_count = 0, .is_closed = false };
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_offset_wire(&loop, 2, &inset));
    defer cad.cad_sketch_offset_free(&inset);
    try testing.expectEqual(@as(u32, 4), inset.segment_count);
    const corner = inset.segments.?[0].start;
    try testing.expect(corner[0] > 1.0 and corner[0] < 3.0);
    try testing.expect(corner[1] > 1.0 and corner[1] < 3.0);
}

test "offset wire rejects a missing wire" {
    var out = cad.c_abi.CadWire2D{ .segments = null, .segment_count = 0, .is_closed = false };
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_sketch_offset_wire(null, 2, &out));
    try testing.expectEqual(@as(u32, 0), out.segment_count);
}
