const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

fn blankSegment() cad.c_abi.CadWireSegment2D {
    return .{
        .type = .Line,
        .start = .{ 0, 0 },
        .end = .{ 10, 0 },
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

test "sketch pattern repeats a wire on a grid and around a center" {
    var grid_seg = blankSegment();
    const grid = cad.c_abi.CadWire2D{
        .segments = @ptrCast(&grid_seg),
        .segment_count = 1,
        .is_closed = false,
    };
    var out: ?[*]cad.c_abi.CadWire2D = null;
    var count: u32 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_pattern_2d(
        &grid,
        0,
        2,
        20,
        2,
        15,
        0,
        0,
        0,
        &out,
        &count,
    ));
    defer cad.cad_sketch_pattern_free(out, count);

    // The stub reports zero wires.
    try testing.expectEqual(@as(u32, 4), count);
    const last = out.?[3].segments.?[0];
    try testing.expectApproxEqAbs(@as(f64, 20), last.start[0], 1e-9);
    try testing.expectApproxEqAbs(@as(f64, 15), last.start[1], 1e-9);
    try testing.expectApproxEqAbs(@as(f64, 30), last.end[0], 1e-9);

    var spin_seg = blankSegment();
    spin_seg.start = .{ 10, 0 };
    spin_seg.end = .{ 12, 0 };
    const radial = cad.c_abi.CadWire2D{
        .segments = @ptrCast(&spin_seg),
        .segment_count = 1,
        .is_closed = false,
    };
    var spun: ?[*]cad.c_abi.CadWire2D = null;
    var spun_count: u32 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_pattern_2d(
        &radial,
        1,
        4,
        0,
        0,
        0,
        0,
        0,
        std.math.tau,
        &spun,
        &spun_count,
    ));
    defer cad.cad_sketch_pattern_free(spun, spun_count);
    try testing.expectEqual(@as(u32, 4), spun_count);
    const quarter = spun.?[1].segments.?[0];
    try testing.expectApproxEqAbs(@as(f64, 0), quarter.start[0], 1e-6);
    try testing.expectApproxEqAbs(@as(f64, 10), quarter.start[1], 1e-6);
}

test "sketch pattern rejects an empty count" {
    var seg = blankSegment();
    const wire = cad.c_abi.CadWire2D{
        .segments = @ptrCast(&seg),
        .segment_count = 1,
        .is_closed = false,
    };
    var out: ?[*]cad.c_abi.CadWire2D = null;
    var count: u32 = 7;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_sketch_pattern_2d(null, 0, 2, 1, 2, 1, 0, 0, 0, &out, &count));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_sketch_pattern_2d(&wire, 0, 0, 1, 2, 1, 0, 0, 0, &out, &count));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_sketch_pattern_2d(&wire, 2, 2, 1, 2, 1, 0, 0, 0, &out, &count));
    try testing.expectEqual(@as(u32, 7), count);
}
