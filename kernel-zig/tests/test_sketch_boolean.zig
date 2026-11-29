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

fn square(origin_x: f64, origin_y: f64, size: f64) [4]cad.c_abi.CadWireSegment2D {
    const x0 = origin_x;
    const y0 = origin_y;
    const x1 = origin_x + size;
    const y1 = origin_y + size;
    return .{
        line(.{ x0, y0 }, .{ x1, y0 }),
        line(.{ x1, y0 }, .{ x1, y1 }),
        line(.{ x1, y1 }, .{ x0, y1 }),
        line(.{ x0, y1 }, .{ x0, y0 }),
    };
}

const Box = struct { min_x: f64, min_y: f64, max_x: f64, max_y: f64 };

fn bounds(wire: cad.c_abi.CadWire2D) Box {
    var box = Box{ .min_x = wire.segments.?[0].start[0], .min_y = wire.segments.?[0].start[1], .max_x = wire.segments.?[0].start[0], .max_y = wire.segments.?[0].start[1] };
    var i: u32 = 0;
    while (i < wire.segment_count) : (i += 1) {
        const p = wire.segments.?[i].start;
        box.min_x = @min(box.min_x, p[0]);
        box.min_y = @min(box.min_y, p[1]);
        box.max_x = @max(box.max_x, p[0]);
        box.max_y = @max(box.max_y, p[1]);
    }
    return box;
}

test "sketch boolean keeps the overlap, the union, and the difference" {
    var a_segs = square(0, 0, 10);
    var b_segs = square(5, 5, 10);
    const a = cad.c_abi.CadWire2D{ .segments = &a_segs, .segment_count = 4, .is_closed = true };
    const b = cad.c_abi.CadWire2D{ .segments = &b_segs, .segment_count = 4, .is_closed = true };

    var overlap = cad.c_abi.CadWire2D{ .segments = null, .segment_count = 0, .is_closed = false };
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_boolean_2d(&a, &b, .Intersect, &overlap));
    defer cad.cad_sketch_boolean_free(&overlap);
    // The stub leaves the output empty.
    try testing.expect(overlap.segment_count >= 3);
    const overlap_box = bounds(overlap);
    try testing.expect(overlap_box.min_x > 4.0 and overlap_box.max_x < 11.0);
    try testing.expect(overlap_box.min_y > 4.0 and overlap_box.max_y < 11.0);
    try testing.expect(overlap_box.max_x - overlap_box.min_x > 4.0);

    var united = cad.c_abi.CadWire2D{ .segments = null, .segment_count = 0, .is_closed = false };
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_boolean_2d(&a, &b, .Union, &united));
    defer cad.cad_sketch_boolean_free(&united);
    try testing.expect(united.segment_count >= 6);
    const union_box = bounds(united);
    try testing.expect(union_box.min_x < 1.0 and union_box.max_x > 14.0);
    try testing.expect(union_box.min_y < 1.0 and union_box.max_y > 14.0);

    var diff = cad.c_abi.CadWire2D{ .segments = null, .segment_count = 0, .is_closed = false };
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_boolean_2d(&a, &b, .Subtract, &diff));
    defer cad.cad_sketch_boolean_free(&diff);
    try testing.expect(diff.segment_count >= 4);
    const diff_box = bounds(diff);
    try testing.expect(diff_box.min_x < 1.0 and diff_box.max_x < 11.0);
    try testing.expect(diff_box.max_y < 11.0);
    var saw_notch = false;
    var i: u32 = 0;
    while (i < diff.segment_count) : (i += 1) {
        const p = diff.segments.?[i].start;
        if (@abs(p[0] - 10.0) < 0.2 and @abs(p[1] - 5.0) < 0.2) saw_notch = true;
    }
    try testing.expect(saw_notch);
}

fn hasEdge(wire: cad.c_abi.CadWire2D, a: [2]f64, b: [2]f64) bool {
    var i: u32 = 0;
    while (i < wire.segment_count) : (i += 1) {
        const s = wire.segments.?[i].start;
        const e = wire.segments.?[i].end;
        const forward = @abs(s[0] - a[0]) < 1e-6 and @abs(s[1] - a[1]) < 1e-6 and @abs(e[0] - b[0]) < 1e-6 and @abs(e[1] - b[1]) < 1e-6;
        const back = @abs(s[0] - b[0]) < 1e-6 and @abs(s[1] - b[1]) < 1e-6 and @abs(e[0] - a[0]) < 1e-6 and @abs(e[1] - a[1]) < 1e-6;
        if (forward or back) return true;
    }
    return false;
}

test "sketch boolean cuts a hole out of a containing square" {
    var a_segs = square(0, 0, 10);
    var b_segs = square(4, 4, 2);
    const a = cad.c_abi.CadWire2D{ .segments = &a_segs, .segment_count = 4, .is_closed = true };
    const b = cad.c_abi.CadWire2D{ .segments = &b_segs, .segment_count = 4, .is_closed = true };
    var diff = cad.c_abi.CadWire2D{ .segments = null, .segment_count = 0, .is_closed = false };
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_boolean_2d(&a, &b, .Subtract, &diff));
    defer cad.cad_sketch_boolean_free(&diff);
    // The hole keeps the cutter edge. Leaving the subject unchanged has only the outer corners.
    try testing.expect(hasEdge(diff, .{ 0, 0 }, .{ 10, 0 }));
    try testing.expect(hasEdge(diff, .{ 4, 4 }, .{ 6, 4 }));
}

test "sketch boolean keeps both squares of a disjoint union" {
    var a_segs = square(0, 0, 10);
    var b_segs = square(20, 20, 2);
    const a = cad.c_abi.CadWire2D{ .segments = &a_segs, .segment_count = 4, .is_closed = true };
    const b = cad.c_abi.CadWire2D{ .segments = &b_segs, .segment_count = 4, .is_closed = true };
    var united = cad.c_abi.CadWire2D{ .segments = null, .segment_count = 0, .is_closed = false };
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_boolean_2d(&a, &b, .Union, &united));
    defer cad.cad_sketch_boolean_free(&united);
    // Sorting both loops around one centroid drops these edges.
    try testing.expect(hasEdge(united, .{ 0, 0 }, .{ 10, 0 }));
    try testing.expect(hasEdge(united, .{ 20, 20 }, .{ 22, 20 }));
}

test "sketch boolean rejects a missing wire" {
    var out = cad.c_abi.CadWire2D{ .segments = null, .segment_count = 0, .is_closed = false };
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_sketch_boolean_2d(null, null, .Union, &out));
    try testing.expectEqual(@as(u32, 0), out.segment_count);
}
