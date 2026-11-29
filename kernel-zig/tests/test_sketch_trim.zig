const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

test "trim removes the curve with the given id" {
    var lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 10, .end_point_id = 11, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 12, .end_point_id = 13, .is_construction = 0 },
    };
    var arcs = [_]cad.c_abi.CadSketchArc2D{
        .{ .id = 3, .center_point_id = 20, .start_point_id = 21, .end_point_id = 22, .radius = 5, .is_construction = 0 },
        .{ .id = 4, .center_point_id = 23, .start_point_id = 24, .end_point_id = 25, .radius = 8, .is_construction = 0 },
    };
    var line_count: u32 = 2;
    var arc_count: u32 = 2;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_trim_curve(&lines, &line_count, &arcs, &arc_count, 1, 5, 0));

    // The stub leaves both counts at 2.
    try testing.expectEqual(@as(u32, 1), line_count);
    try testing.expectEqual(@as(u32, 2), lines[0].id);
    try testing.expectEqual(@as(u32, 2), arc_count);

    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_trim_curve(&lines, &line_count, &arcs, &arc_count, 4, 1, 1));
    try testing.expectEqual(@as(u32, 1), arc_count);
    try testing.expectEqual(@as(u32, 3), arcs[0].id);
    try testing.expectEqual(@as(u32, 1), line_count);
}

test "trim rejects an unknown curve and a non-finite click" {
    var lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 10, .end_point_id = 11, .is_construction = 0 },
    };
    var line_count: u32 = 1;
    var arc_count: u32 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_sketch_trim_curve(&lines, &line_count, null, &arc_count, 9, 0, 0));
    try testing.expectEqual(@as(u32, 1), line_count);
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_sketch_trim_curve(&lines, &line_count, null, &arc_count, 1, std.math.nan(f64), 0));
    try testing.expectEqual(@as(u32, 1), line_count);
}

test "trim shortens a line to the click" {
    var points = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 10, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindTrimPoints(&points);
    defer cad.sketch2d.bindTrimPoints(null);

    var lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 10, .end_point_id = 11, .is_construction = 0 },
    };
    var line_count: u32 = 1;
    var arc_count: u32 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_trim_curve(&lines, &line_count, null, &arc_count, 1, 6, 0));
    try testing.expectEqual(@as(u32, 1), line_count);
    try testing.expectApproxEqAbs(@as(f64, 6), points[1].x, 1e-6);
    try testing.expectApproxEqAbs(@as(f64, 0), points[1].y, 1e-6);
    try testing.expectApproxEqAbs(@as(f64, 0), points[0].x, 1e-6);
}

test "trim shortens an arc to the click" {
    var points = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 20, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindTrimPoints(&points);
    defer cad.sketch2d.bindTrimPoints(null);

    var arcs = [_]cad.c_abi.CadSketchArc2D{
        .{ .id = 3, .center_point_id = 20, .start_point_id = 21, .end_point_id = 22, .radius = 1, .is_construction = 0 },
    };
    var line_count: u32 = 0;
    var arc_count: u32 = 1;
    const click_y = @sqrt(0.75);
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch_trim_curve(null, &line_count, &arcs, &arc_count, 3, 0.5, click_y));
    try testing.expectEqual(@as(u32, 1), arc_count);
    try testing.expectApproxEqAbs(@as(f64, 0.5), points[2].x, 1e-6);
    try testing.expectApproxEqAbs(click_y, points[2].y, 1e-6);
    try testing.expectApproxEqAbs(@as(f64, 1), points[1].x, 1e-6);
}
