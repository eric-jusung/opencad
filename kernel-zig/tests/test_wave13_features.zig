const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

fn nearPoint(points: []const cad.c_abi.CadSketchPoint2D, x: f64, y: f64) bool {
    for (points) |p| {
        if (@abs(p.x - x) < 1e-4 and @abs(p.y - y) < 1e-4) return true;
    }
    return false;
}

fn lineJoins(
    lines: []const cad.c_abi.CadSketchLine2D,
    points: []const cad.c_abi.CadSketchPoint2D,
    x0: f64,
    y0: f64,
    x1: f64,
    y1: f64,
) bool {
    const a = pointIdAt(points, x0, y0);
    const b = pointIdAt(points, x1, y1);
    if (a == 0 or b == 0) return false;
    for (lines) |l| {
        if (l.start_point_id == a and l.end_point_id == b) return true;
        if (l.start_point_id == b and l.end_point_id == a) return true;
    }
    return false;
}

fn pointIdAt(points: []const cad.c_abi.CadSketchPoint2D, x: f64, y: f64) u32 {
    for (points) |p| {
        if (@abs(p.x - x) < 1e-4 and @abs(p.y - y) < 1e-4) return p.id;
    }
    return 0;
}

test "Wave 13: 2D Sketch Modifiers & Region Extraction" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();

    // Test 2D Fillet
    var pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 10, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 0, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 0, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 0, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
    };
    var pt_count: u32 = 3;
    var lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
    };
    var out_arcs: [1]cad.c_abi.CadSketchArc2D = undefined;
    var arc_count: u32 = 0;

    const f_st = cad.cad_sketch_fillet_2d(
        &pts,
        &pt_count,
        &lines,
        2,
        &out_arcs,
        &arc_count,
        1,
        2,
        2.0,
    );
    try testing.expectEqual(cad.CadStatus.Ok, f_st);
    try testing.expectEqual(@as(u32, 1), arc_count);
    try testing.expectApproxEqAbs(@as(f64, 2.0), out_arcs[0].radius, 1e-4);
    try testing.expectEqual(@as(u32, 5), pt_count);
    try testing.expect(nearPoint(&pts, 0, 2));
    try testing.expect(nearPoint(&pts, 2, 0));
    try testing.expect(nearPoint(&pts, 2, 2));
    try testing.expectEqual(out_arcs[0].center_point_id, pointIdAt(&pts, 2, 2));

    // Test 2D Chamfer
    var chamfer_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 0, .start_point_id = 0, .end_point_id = 0, .is_construction = 0 },
    };
    var line_count: u32 = 2;
    const c_st = cad.cad_sketch_chamfer_2d(
        &pts,
        &pt_count,
        &chamfer_lines,
        &line_count,
        1,
        2,
        3.0,
    );
    try testing.expectEqual(cad.CadStatus.Ok, c_st);

    var ch_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 10, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 0, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
    };
    var ch_count: u32 = 3;
    var ch_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 0, .start_point_id = 0, .end_point_id = 0, .is_construction = 0 },
    };
    var ch_line_count: u32 = 2;
    const corner_st = cad.cad_sketch_chamfer_2d(
        &ch_pts,
        &ch_count,
        &ch_lines,
        &ch_line_count,
        1,
        2,
        3.0,
    );
    try testing.expectEqual(cad.CadStatus.Ok, corner_st);
    try testing.expectEqual(@as(u32, 4), ch_count);
    try testing.expect(nearPoint(&ch_pts, 0, 3));
    try testing.expect(nearPoint(&ch_pts, 3, 0));
    try testing.expectEqual(@as(u32, 3), ch_line_count);
    try testing.expect(lineJoins(&ch_lines, &ch_pts, 0, 3, 3, 0));

    // Test 2D Region Extraction (Shoelace formula)
    var box_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 1, .is_construction = 0 },
    };
    var out_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var out_reg_count: u32 = 0;
    const reg_st = cad.cad_sketch_extract_regions(
        &box_lines,
        4,
        null,
        0,
        &out_regions,
        &out_reg_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, reg_st);
    try testing.expectEqual(@as(u32, 1), out_reg_count);
    if (out_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 100.0), r[0].area, 1e-4);
        cad.cad_sketch_regions_free(out_regions);
    }

    var rect_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 4, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0, .y = 6, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&rect_pts);
    defer cad.sketch2d.bindRegionPoints(null);
    var rect_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var rect_count: u32 = 0;
    const rect_st = cad.cad_sketch_extract_regions(
        &box_lines,
        4,
        null,
        0,
        &rect_regions,
        &rect_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, rect_st);
    try testing.expectEqual(@as(u32, 1), rect_count);
    try testing.expect(rect_regions != null);
    if (rect_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 24.0), r[0].area, 1e-4);
        cad.cad_sketch_regions_free(rect_regions);
    }

    var shuffled = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 1, .is_construction = 0 },
    };
    var shuffle_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var shuffle_count: u32 = 0;
    const shuffle_st = cad.cad_sketch_extract_regions(
        &shuffled,
        4,
        null,
        0,
        &shuffle_regions,
        &shuffle_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, shuffle_st);
    try testing.expectEqual(@as(u32, 1), shuffle_count);
    try testing.expect(shuffle_regions != null);
    if (shuffle_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 24.0), r[0].area, 1e-4);
        cad.cad_sketch_regions_free(shuffle_regions);
    }

    var reversed = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 1, .end_point_id = 4, .is_construction = 0 },
    };
    var reverse_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var reverse_count: u32 = 0;
    const reverse_st = cad.cad_sketch_extract_regions(
        &reversed,
        4,
        null,
        0,
        &reverse_regions,
        &reverse_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, reverse_st);
    try testing.expectEqual(@as(u32, 1), reverse_count);
    try testing.expect(reverse_regions != null);
    if (reverse_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 24.0), r[0].area, 1e-4);
        cad.cad_sketch_regions_free(reverse_regions);
    }

    var both_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 4, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 10, .y = 10, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 12, .y = 10, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 12, .y = 12, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 10, .y = 12, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&both_pts);
    var both_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 1, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 5, .end_point_id = 6, .is_construction = 0 },
        .{ .id = 6, .start_point_id = 6, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 7, .start_point_id = 7, .end_point_id = 8, .is_construction = 0 },
        .{ .id = 8, .start_point_id = 8, .end_point_id = 5, .is_construction = 0 },
    };
    var both_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var both_count: u32 = 0;
    const both_st = cad.cad_sketch_extract_regions(
        &both_lines,
        8,
        null,
        0,
        &both_regions,
        &both_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, both_st);
    try testing.expectEqual(@as(u32, 2), both_count);
    try testing.expect(both_regions != null);
    if (both_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 24.0), r[0].area, 1e-4);
        try testing.expectApproxEqAbs(@as(f64, 4.0), r[1].area, 1e-4);
        try testing.expectEqual(@as(u8, 1), r[0].is_outer);
        try testing.expectEqual(@as(u8, 1), r[1].is_outer);
        cad.cad_sketch_regions_free(both_regions);
    }

    var hole_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 4, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 1, .y = 3, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&hole_pts);
    var hole_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 1, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 5, .end_point_id = 6, .is_construction = 0 },
        .{ .id = 6, .start_point_id = 6, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 7, .start_point_id = 7, .end_point_id = 8, .is_construction = 0 },
        .{ .id = 8, .start_point_id = 8, .end_point_id = 5, .is_construction = 0 },
    };
    var hole_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var hole_count: u32 = 0;
    const hole_st = cad.cad_sketch_extract_regions(
        &hole_lines,
        8,
        null,
        0,
        &hole_regions,
        &hole_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, hole_st);
    try testing.expectEqual(@as(u32, 2), hole_count);
    try testing.expect(hole_regions != null);
    if (hole_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 24.0), r[0].area, 1e-4);
        try testing.expectEqual(@as(u8, 1), r[0].is_outer);
        try testing.expectApproxEqAbs(@as(f64, 4.0), r[1].area, 1e-4);
        try testing.expectEqual(@as(u8, 0), r[1].is_outer);
        cad.cad_sketch_regions_free(hole_regions);
    }

    var isle_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 4, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 1, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 1.5, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 2.5, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 2.5, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1.5, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&isle_pts);
    var isle_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 1, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 5, .end_point_id = 6, .is_construction = 0 },
        .{ .id = 6, .start_point_id = 6, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 7, .start_point_id = 7, .end_point_id = 8, .is_construction = 0 },
        .{ .id = 8, .start_point_id = 8, .end_point_id = 5, .is_construction = 0 },
        .{ .id = 9, .start_point_id = 9, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 10, .start_point_id = 10, .end_point_id = 11, .is_construction = 0 },
        .{ .id = 11, .start_point_id = 11, .end_point_id = 12, .is_construction = 0 },
        .{ .id = 12, .start_point_id = 12, .end_point_id = 9, .is_construction = 0 },
    };
    var isle_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var isle_count: u32 = 0;
    const isle_st = cad.cad_sketch_extract_regions(
        &isle_lines,
        12,
        null,
        0,
        &isle_regions,
        &isle_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, isle_st);
    try testing.expectEqual(@as(u32, 3), isle_count);
    try testing.expect(isle_regions != null);
    if (isle_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 24.0), r[0].area, 1e-4);
        try testing.expectEqual(@as(u8, 1), r[0].is_outer);
        try testing.expectApproxEqAbs(@as(f64, 4.0), r[1].area, 1e-4);
        try testing.expectEqual(@as(u8, 0), r[1].is_outer);
        try testing.expectApproxEqAbs(@as(f64, 1.0), r[2].area, 1e-4);
        try testing.expectEqual(@as(u8, 1), r[2].is_outer);
        cad.cad_sketch_regions_free(isle_regions);
    }

    var circle_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&circle_pts);
    var circle_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var circle_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var circle_count: u32 = 0;
    const circle_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &circle_arcs,
        1,
        &circle_regions,
        &circle_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, circle_st);
    try testing.expectEqual(@as(u32, 1), circle_count);
    try testing.expect(circle_regions != null);
    if (circle_regions) |r| {
        try testing.expectApproxEqAbs(std.math.pi, r[0].area, 1e-9);
        try testing.expectEqual(@as(u8, 1), r[0].is_outer);
        cad.cad_sketch_regions_free(circle_regions);
    }

    circle_arcs[0].is_construction = 1;
    var guide_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var guide_count: u32 = 0;
    const guide_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &circle_arcs,
        1,
        &guide_regions,
        &guide_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, guide_st);
    try testing.expectEqual(@as(u32, 0), guide_count);
    cad.cad_sketch_regions_free(guide_regions);

    var nested_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 2,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var nested_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var nested_count: u32 = 0;
    const nested_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &nested_arcs,
        2,
        &nested_regions,
        &nested_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, nested_st);
    try testing.expectEqual(@as(u32, 2), nested_count);
    try testing.expect(nested_regions != null);
    if (nested_regions) |r| {
        try testing.expectApproxEqAbs(4.0 * std.math.pi, r[0].area, 1e-9);
        try testing.expectEqual(@as(u8, 1), r[0].is_outer);
        try testing.expectApproxEqAbs(std.math.pi, r[1].area, 1e-9);
        try testing.expectEqual(@as(u8, 0), r[1].is_outer);
        cad.cad_sketch_regions_free(nested_regions);
    }

    var fit_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 4, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 2, .y = 3, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&fit_pts);
    var fit_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 1, .is_construction = 0 },
    };
    var spill = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 5,
            .start_point_id = 5,
            .end_point_id = 5,
            .radius = 10,
            .is_construction = 0,
        },
    };
    var spill_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var spill_count: u32 = 0;
    const spill_st = cad.cad_sketch_extract_regions(
        &fit_lines,
        4,
        &spill,
        1,
        &spill_regions,
        &spill_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, spill_st);
    try testing.expectEqual(@as(u32, 2), spill_count);
    try testing.expect(spill_regions != null);
    if (spill_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 24.0), r[0].area, 1e-4);
        try testing.expectEqual(@as(u8, 0), r[0].is_outer);
        try testing.expectEqual(@as(u8, 1), r[1].is_outer);
        cad.cad_sketch_regions_free(spill_regions);
    }

    var pocket = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 5,
            .start_point_id = 5,
            .end_point_id = 5,
            .radius = 0.5,
            .is_construction = 0,
        },
    };
    var pocket_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var pocket_count: u32 = 0;
    const pocket_st = cad.cad_sketch_extract_regions(
        &fit_lines,
        4,
        &pocket,
        1,
        &pocket_regions,
        &pocket_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, pocket_st);
    try testing.expectEqual(@as(u32, 2), pocket_count);
    try testing.expect(pocket_regions != null);
    if (pocket_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 24.0), r[0].area, 1e-4);
        try testing.expectEqual(@as(u8, 1), r[0].is_outer);
        try testing.expectApproxEqAbs(0.25 * std.math.pi, r[1].area, 1e-9);
        try testing.expectEqual(@as(u8, 0), r[1].is_outer);
        cad.cad_sketch_regions_free(pocket_regions);
    }

    var guide_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 1 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 1 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 1 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 1, .is_construction = 1 },
    };
    var guide_line_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var guide_line_count: u32 = 0;
    const guide_line_st = cad.cad_sketch_extract_regions(
        &guide_lines,
        4,
        null,
        0,
        &guide_line_regions,
        &guide_line_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, guide_line_st);
    try testing.expectEqual(@as(u32, 0), guide_line_count);
    cad.cad_sketch_regions_free(guide_line_regions);

    var open_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 1, .is_construction = 1 },
    };
    var open_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var open_count: u32 = 0;
    const open_st = cad.cad_sketch_extract_regions(
        &open_lines,
        4,
        null,
        0,
        &open_regions,
        &open_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, open_st);
    try testing.expectEqual(@as(u32, 0), open_count);
    cad.cad_sketch_regions_free(open_regions);

    var meet_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&meet_pts);
    var meet_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var meet_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var meet_count: u32 = 0;
    const meet_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &meet_arcs,
        1,
        &meet_regions,
        &meet_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, meet_st);
    try testing.expectEqual(@as(u32, 1), meet_count);
    try testing.expect(meet_regions != null);
    if (meet_regions) |r| {
        try testing.expectApproxEqAbs(std.math.pi, r[0].area, 1e-9);
        try testing.expectEqual(@as(u8, 1), r[0].is_outer);
        cad.cad_sketch_regions_free(meet_regions);
    }

    var chain_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 4, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&chain_pts);
    var chain_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
    };
    var chain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var chain_count: u32 = 0;
    const chain_st = cad.cad_sketch_extract_regions(
        &chain_lines,
        4,
        null,
        0,
        &chain_regions,
        &chain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, chain_st);
    try testing.expectEqual(@as(u32, 1), chain_count);
    try testing.expect(chain_regions != null);
    if (chain_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 24.0), r[0].area, 1e-4);
        cad.cad_sketch_regions_free(chain_regions);
    }

    var corner_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 4, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0, .y = 6, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&corner_pts);
    var corner_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 6, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 1, .is_construction = 0 },
    };
    var corner_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var corner_count: u32 = 0;
    const join_st = cad.cad_sketch_extract_regions(
        &corner_lines,
        4,
        null,
        0,
        &corner_regions,
        &corner_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, join_st);
    try testing.expectEqual(@as(u32, 1), corner_count);
    try testing.expect(corner_regions != null);
    if (corner_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 24.0), r[0].area, 1e-4);
        cad.cad_sketch_regions_free(corner_regions);
    }

    var spur_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 4, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0, .y = 6, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&spur_pts);
    var spur_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 7, .end_point_id = 8, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 6, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 4, .end_point_id = 1, .is_construction = 0 },
    };
    var spur_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var spur_count: u32 = 0;
    const spur_st = cad.cad_sketch_extract_regions(
        &spur_lines,
        5,
        null,
        0,
        &spur_regions,
        &spur_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, spur_st);
    try testing.expectEqual(@as(u32, 1), spur_count);
    try testing.expect(spur_regions != null);
    if (spur_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 24.0), r[0].area, 1e-4);
        cad.cad_sketch_regions_free(spur_regions);
    }

    var short_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 4, .y = 6, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&short_pts);
    var short_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 9, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 4, .end_point_id = 1, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 6, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
    };
    var short_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var short_count: u32 = 0;
    const short_st = cad.cad_sketch_extract_regions(
        &short_lines,
        5,
        null,
        0,
        &short_regions,
        &short_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, short_st);
    try testing.expectEqual(@as(u32, 2), short_count);
    try testing.expect(short_regions != null);
    if (short_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 12.0), r[0].area, 1e-4);
        try testing.expectApproxEqAbs(@as(f64, 12.0), r[1].area, 1e-4);
        cad.cad_sketch_regions_free(short_regions);
    }

    var tee_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 4, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 2, .y = 6, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&tee_pts);
    var tee_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 1, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 5, .end_point_id = 6, .is_construction = 0 },
    };
    var tee_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var tee_count: u32 = 0;
    const tee_st = cad.cad_sketch_extract_regions(
        &tee_lines,
        5,
        null,
        0,
        &tee_regions,
        &tee_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, tee_st);
    try testing.expectEqual(@as(u32, 2), tee_count);
    try testing.expect(tee_regions != null);
    if (tee_regions) |r| {
        try testing.expectApproxEqAbs(@as(f64, 12.0), r[0].area, 1e-4);
        try testing.expectApproxEqAbs(@as(f64, 12.0), r[1].area, 1e-4);
        cad.cad_sketch_regions_free(tee_regions);
    }

    var cross_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 4, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 4, .y = 6, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0, .y = 6, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&cross_pts);
    var cross_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 4, .end_point_id = 1, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 1, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 6, .start_point_id = 2, .end_point_id = 4, .is_construction = 0 },
    };
    var cross_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var cross_count: u32 = 0;
    const cross_st = cad.cad_sketch_extract_regions(
        &cross_lines,
        6,
        null,
        0,
        &cross_regions,
        &cross_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, cross_st);
    try testing.expectEqual(@as(u32, 4), cross_count);
    try testing.expect(cross_regions != null);
    if (cross_regions) |r| {
        var face: usize = 0;
        while (face < 4) : (face += 1) {
            try testing.expectApproxEqAbs(@as(f64, 6.0), r[face].area, 1e-4);
        }
        cad.cad_sketch_regions_free(cross_regions);
    }

    var diam_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 0, .y = -1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&diam_pts);
    var diam_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
    };
    var diam_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var diam_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var diam_count: u32 = 0;
    const diam_st = cad.cad_sketch_extract_regions(
        &diam_lines,
        1,
        &diam_arcs,
        1,
        &diam_regions,
        &diam_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, diam_st);
    try testing.expectEqual(@as(u32, 2), diam_count);
    try testing.expect(diam_regions != null);
    if (diam_regions) |r| {
        try testing.expectApproxEqAbs(std.math.pi * 0.5, r[0].area, 1e-9);
        try testing.expectApproxEqAbs(std.math.pi * 0.5, r[1].area, 1e-9);
        cad.cad_sketch_regions_free(diam_regions);
    }

    var quad_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 0, .y = -1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = -1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&quad_pts);
    var quad_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
    };
    var quad_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var quad_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var quad_count: u32 = 0;
    const quad_st = cad.cad_sketch_extract_regions(
        &quad_lines,
        2,
        &quad_arcs,
        1,
        &quad_regions,
        &quad_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, quad_st);
    try testing.expectEqual(@as(u32, 4), quad_count);
    try testing.expect(quad_regions != null);
    if (quad_regions) |r| {
        var face: usize = 0;
        while (face < 4) : (face += 1) {
            try testing.expectApproxEqAbs(std.math.pi * 0.25, r[face].area, 1e-9);
        }
        cad.cad_sketch_regions_free(quad_regions);
    }

    var chord_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&chord_pts);
    var chord_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
    };
    var chord_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var chord_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var chord_count: u32 = 0;
    const chord_st = cad.cad_sketch_extract_regions(
        &chord_lines,
        1,
        &chord_arcs,
        1,
        &chord_regions,
        &chord_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, chord_st);
    try testing.expectEqual(@as(u32, 2), chord_count);
    try testing.expect(chord_regions != null);
    if (chord_regions) |r| {
        const minor = std.math.pi * 0.25 - 0.5;
        const major = std.math.pi * 0.75 + 0.5;
        const lo = @min(r[0].area, r[1].area);
        const hi = @max(r[0].area, r[1].area);
        try testing.expectApproxEqAbs(minor, lo, 1e-9);
        try testing.expectApproxEqAbs(major, hi, 1e-9);
        cad.cad_sketch_regions_free(chord_regions);
    }

    var secant_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = -2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&secant_pts);
    var secant_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
    };
    var secant_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var secant_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var secant_count: u32 = 0;
    const secant_st = cad.cad_sketch_extract_regions(
        &secant_lines,
        1,
        &secant_arcs,
        1,
        &secant_regions,
        &secant_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, secant_st);
    try testing.expectEqual(@as(u32, 2), secant_count);
    try testing.expect(secant_regions != null);
    if (secant_regions) |r| {
        try testing.expectApproxEqAbs(std.math.pi * 0.5, r[0].area, 1e-9);
        try testing.expectApproxEqAbs(std.math.pi * 0.5, r[1].area, 1e-9);
        cad.cad_sketch_regions_free(secant_regions);
    }

    var offset_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = -2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&offset_pts);
    var offset_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
    };
    var offset_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var offset_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var offset_count: u32 = 0;
    const offset_st = cad.cad_sketch_extract_regions(
        &offset_lines,
        1,
        &offset_arcs,
        1,
        &offset_regions,
        &offset_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, offset_st);
    try testing.expectEqual(@as(u32, 2), offset_count);
    try testing.expect(offset_regions != null);
    if (offset_regions) |r| {
        const minor = std.math.pi / 3.0 - @sqrt(3.0) / 4.0;
        const major = 2.0 * std.math.pi / 3.0 + @sqrt(3.0) / 4.0;
        const lo = @min(r[0].area, r[1].area);
        const hi = @max(r[0].area, r[1].area);
        try testing.expectApproxEqAbs(minor, lo, 1e-9);
        try testing.expectApproxEqAbs(major, hi, 1e-9);
        cad.cad_sketch_regions_free(offset_regions);
    }

    var pair_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = -2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = -2, .y = -0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 2, .y = -0.5, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&pair_pts);
    var pair_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
    };
    var pair_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var pair_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var pair_count: u32 = 0;
    const pair_st = cad.cad_sketch_extract_regions(
        &pair_lines,
        2,
        &pair_arcs,
        1,
        &pair_regions,
        &pair_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, pair_st);
    try testing.expectEqual(@as(u32, 3), pair_count);
    try testing.expect(pair_regions != null);
    if (pair_regions) |r| {
        const cap = std.math.pi / 3.0 - @sqrt(3.0) / 4.0;
        const band = std.math.pi / 3.0 + @sqrt(3.0) / 2.0;
        var caps: usize = 0;
        var bands: usize = 0;
        var face: usize = 0;
        while (face < 3) : (face += 1) {
            if (@abs(r[face].area - cap) < 1e-8) caps += 1;
            if (@abs(r[face].area - band) < 1e-8) bands += 1;
        }
        try testing.expectEqual(@as(usize, 2), caps);
        try testing.expectEqual(@as(usize, 1), bands);
        cad.cad_sketch_regions_free(pair_regions);
    }

    var mixed_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = -2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = -2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&mixed_pts);
    var mixed_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
    };
    var mixed_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var mixed_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var mixed_count: u32 = 0;
    const mixed_st = cad.cad_sketch_extract_regions(
        &mixed_lines,
        2,
        &mixed_arcs,
        1,
        &mixed_regions,
        &mixed_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, mixed_st);
    try testing.expectEqual(@as(u32, 3), mixed_count);
    try testing.expect(mixed_regions != null);
    if (mixed_regions) |r| {
        const half = std.math.pi * 0.5;
        const cap = std.math.pi / 3.0 - @sqrt(3.0) / 4.0;
        const band = std.math.pi / 6.0 + @sqrt(3.0) / 4.0;
        var halves: usize = 0;
        var caps: usize = 0;
        var bands: usize = 0;
        var face: usize = 0;
        while (face < 3) : (face += 1) {
            if (@abs(r[face].area - half) < 1e-8) halves += 1;
            if (@abs(r[face].area - cap) < 1e-8) caps += 1;
            if (@abs(r[face].area - band) < 1e-8) bands += 1;
        }
        try testing.expectEqual(@as(usize, 1), halves);
        try testing.expectEqual(@as(usize, 1), caps);
        try testing.expectEqual(@as(usize, 1), bands);
        cad.cad_sketch_regions_free(mixed_regions);
    }

    var sided_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = -2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = -2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = -2, .y = -0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 2, .y = -0.5, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&sided_pts);
    var sided_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 6, .end_point_id = 7, .is_construction = 0 },
    };
    var sided_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var sided_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sided_count: u32 = 0;
    const sided_st = cad.cad_sketch_extract_regions(
        &sided_lines,
        3,
        &sided_arcs,
        1,
        &sided_regions,
        &sided_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sided_st);
    try testing.expectEqual(@as(u32, 4), sided_count);
    try testing.expect(sided_regions != null);
    if (sided_regions) |r| {
        const cap = std.math.pi / 3.0 - @sqrt(3.0) / 4.0;
        const band = std.math.pi / 6.0 + @sqrt(3.0) / 4.0;
        var caps: usize = 0;
        var bands: usize = 0;
        var face: usize = 0;
        while (face < 4) : (face += 1) {
            if (@abs(r[face].area - cap) < 1e-8) caps += 1;
            if (@abs(r[face].area - band) < 1e-8) bands += 1;
        }
        try testing.expectEqual(@as(usize, 2), caps);
        try testing.expectEqual(@as(usize, 2), bands);
        cad.cad_sketch_regions_free(sided_regions);
    }

    const high = @sqrt(3.0) / 2.0;
    var stack_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = -2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = -2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = -2, .y = high, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 2, .y = high, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&stack_pts);
    var stack_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 6, .end_point_id = 7, .is_construction = 0 },
    };
    var stack_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var stack_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var stack_count: u32 = 0;
    const stack_st = cad.cad_sketch_extract_regions(
        &stack_lines,
        3,
        &stack_arcs,
        1,
        &stack_regions,
        &stack_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, stack_st);
    try testing.expectEqual(@as(u32, 4), stack_count);
    try testing.expect(stack_regions != null);
    if (stack_regions) |r| {
        const want = [_]f64{
            std.math.pi * 0.5,
            std.math.pi / 6.0 + @sqrt(3.0) / 4.0,
            std.math.pi / 6.0,
            std.math.pi / 6.0 - @sqrt(3.0) / 4.0,
        };
        var seen = [_]bool{ false, false, false, false };
        var face: usize = 0;
        while (face < 4) : (face += 1) {
            var match: usize = 0;
            while (match < want.len) : (match += 1) {
                if (!seen[match] and @abs(r[face].area - want[match]) < 1e-8) {
                    seen[match] = true;
                    break;
                }
            }
        }
        for (seen) |flag| try testing.expect(flag);
        cad.cad_sketch_regions_free(stack_regions);
    }

    var xchord_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = -2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0.5, .y = 2, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&xchord_pts);
    var xchord_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
    };
    var xchord_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var xchord_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var xchord_count: u32 = 0;
    const xchord_st = cad.cad_sketch_extract_regions(
        &xchord_lines,
        2,
        &xchord_arcs,
        1,
        &xchord_regions,
        &xchord_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, xchord_st);
    try testing.expectEqual(@as(u32, 4), xchord_count);
    try testing.expect(xchord_regions != null);
    if (xchord_regions) |r| {
        const small = std.math.pi / 6.0 - @sqrt(3.0) / 8.0;
        const large = std.math.pi / 3.0 + @sqrt(3.0) / 8.0;
        var smalls: usize = 0;
        var larges: usize = 0;
        var face: usize = 0;
        while (face < 4) : (face += 1) {
            if (@abs(r[face].area - small) < 1e-8) smalls += 1;
            if (@abs(r[face].area - large) < 1e-8) larges += 1;
        }
        try testing.expectEqual(@as(usize, 2), smalls);
        try testing.expectEqual(@as(usize, 2), larges);
        cad.cad_sketch_regions_free(xchord_regions);
    }

    var twin_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = -2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0.5, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = -0.5, .y = -2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = -0.5, .y = 2, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&twin_pts);
    var twin_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 6, .end_point_id = 7, .is_construction = 0 },
    };
    var twin_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var twin_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twin_count: u32 = 0;
    const twin_st = cad.cad_sketch_extract_regions(
        &twin_lines,
        3,
        &twin_arcs,
        1,
        &twin_regions,
        &twin_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twin_st);
    try testing.expectEqual(@as(u32, 6), twin_count);
    try testing.expect(twin_regions != null);
    if (twin_regions) |r| {
        const small = std.math.pi / 6.0 - @sqrt(3.0) / 8.0;
        const band = std.math.pi / 6.0 + @sqrt(3.0) / 4.0;
        var smalls: usize = 0;
        var bands: usize = 0;
        var face: usize = 0;
        while (face < 6) : (face += 1) {
            if (@abs(r[face].area - small) < 1e-8) smalls += 1;
            if (@abs(r[face].area - band) < 1e-8) bands += 1;
        }
        try testing.expectEqual(@as(usize, 4), smalls);
        try testing.expectEqual(@as(usize, 2), bands);
        cad.cad_sketch_regions_free(twin_regions);
    }

    var xpair_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 0.5, .y = -2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = -2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&xpair_pts);
    var xpair_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
    };
    var xpair_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var xpair_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var xpair_count: u32 = 0;
    const xpair_st = cad.cad_sketch_extract_regions(
        &xpair_lines,
        2,
        &xpair_arcs,
        1,
        &xpair_regions,
        &xpair_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, xpair_st);
    try testing.expectEqual(@as(u32, 4), xpair_count);
    try testing.expect(xpair_regions != null);
    if (xpair_regions) |r| {
        const corner = std.math.pi / 12.0 + 0.25 - @sqrt(3.0) / 4.0;
        const side = std.math.pi / 4.0 - 0.25;
        const rest = 5.0 * std.math.pi / 12.0 + 0.25 + @sqrt(3.0) / 4.0;
        var corners: usize = 0;
        var sides: usize = 0;
        var rests: usize = 0;
        var face: usize = 0;
        while (face < 4) : (face += 1) {
            if (@abs(r[face].area - corner) < 1e-8) corners += 1;
            if (@abs(r[face].area - side) < 1e-8) sides += 1;
            if (@abs(r[face].area - rest) < 1e-8) rests += 1;
        }
        try testing.expectEqual(@as(usize, 1), corners);
        try testing.expectEqual(@as(usize, 2), sides);
        try testing.expectEqual(@as(usize, 1), rests);
        cad.cad_sketch_regions_free(xpair_regions);
    }

    var gate_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = -2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = -2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 0.5, .y = -2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 2, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&gate_pts);
    var gate_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 6, .end_point_id = 7, .is_construction = 0 },
    };
    var gate_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var gate_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var gate_count: u32 = 0;
    const gate_st = cad.cad_sketch_extract_regions(
        &gate_lines,
        3,
        &gate_arcs,
        1,
        &gate_regions,
        &gate_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, gate_st);
    try testing.expectEqual(@as(u32, 6), gate_count);
    try testing.expect(gate_regions != null);
    if (gate_regions) |r| {
        const want = [_]f64{
            std.math.pi / 6.0 - @sqrt(3.0) / 8.0,
            std.math.pi / 3.0 + @sqrt(3.0) / 8.0,
            std.math.pi / 12.0 + 0.25 - @sqrt(3.0) / 4.0,
            std.math.pi / 4.0 - 0.25,
            std.math.pi / 12.0 - 0.25 + @sqrt(3.0) / 8.0,
            std.math.pi / 12.0 + 0.25 + @sqrt(3.0) / 8.0,
        };
        var seen = [_]bool{ false, false, false, false, false, false };
        var face: usize = 0;
        while (face < 6) : (face += 1) {
            var slot: usize = 0;
            while (slot < want.len) : (slot += 1) {
                if (!seen[slot] and @abs(r[face].area - want[slot]) < 1e-8) {
                    seen[slot] = true;
                    break;
                }
            }
        }
        for (seen) |flag| try testing.expect(flag);
        cad.cad_sketch_regions_free(gate_regions);
    }

    var flank_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = -2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = -2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 2, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = -2, .y = -0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 2, .y = -0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0.5, .y = -2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 0.5, .y = 2, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&flank_pts);
    var flank_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 6, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 8, .end_point_id = 9, .is_construction = 0 },
    };
    var flank_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 1,
            .end_point_id = 1,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var flank_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var flank_count: u32 = 0;
    const flank_st = cad.cad_sketch_extract_regions(
        &flank_lines,
        4,
        &flank_arcs,
        1,
        &flank_regions,
        &flank_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, flank_st);
    try testing.expectEqual(@as(u32, 8), flank_count);
    try testing.expect(flank_regions != null);
    if (flank_regions) |r| {
        const corner = std.math.pi / 12.0 + 0.25 - @sqrt(3.0) / 4.0;
        const cap = std.math.pi / 4.0 - 0.25;
        const near = std.math.pi / 12.0 - 0.25 + @sqrt(3.0) / 8.0;
        const far = std.math.pi / 12.0 + 0.25 + @sqrt(3.0) / 8.0;
        var corners: usize = 0;
        var caps: usize = 0;
        var nears: usize = 0;
        var fars: usize = 0;
        var face: usize = 0;
        while (face < 8) : (face += 1) {
            if (@abs(r[face].area - corner) < 1e-8) corners += 1;
            if (@abs(r[face].area - cap) < 1e-8) caps += 1;
            if (@abs(r[face].area - near) < 1e-8) nears += 1;
            if (@abs(r[face].area - far) < 1e-8) fars += 1;
        }
        try testing.expectEqual(@as(usize, 2), corners);
        try testing.expectEqual(@as(usize, 2), caps);
        try testing.expectEqual(@as(usize, 2), nears);
        try testing.expectEqual(@as(usize, 2), fars);
        cad.cad_sketch_regions_free(flank_regions);
    }

    var arcseg_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&arcseg_pts);
    var arcseg_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
    };
    var arcseg_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 2,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var arcseg_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var arcseg_count: u32 = 0;
    const arcseg_st = cad.cad_sketch_extract_regions(
        &arcseg_lines,
        1,
        &arcseg_arcs,
        1,
        &arcseg_regions,
        &arcseg_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, arcseg_st);
    try testing.expectEqual(@as(u32, 1), arcseg_count);
    try testing.expect(arcseg_regions != null);
    if (arcseg_regions) |r| {
        try testing.expect(@abs(r[0].area - (std.math.pi / 4.0 - 0.5)) < 1e-8);
        cad.cad_sketch_regions_free(arcseg_regions);
    }

    var sector_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&sector_pts);
    var sector_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 1, .end_point_id = 3, .is_construction = 0 },
    };
    var sector_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 2,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var sector_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sector_count: u32 = 0;
    const sector_st = cad.cad_sketch_extract_regions(
        &sector_lines,
        2,
        &sector_arcs,
        1,
        &sector_regions,
        &sector_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sector_st);
    try testing.expectEqual(@as(u32, 1), sector_count);
    try testing.expect(sector_regions != null);
    if (sector_regions) |r| {
        try testing.expect(@abs(r[0].area - (std.math.pi / 4.0)) < 1e-8);
        cad.cad_sketch_regions_free(sector_regions);
    }

    var pie_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&pie_pts);
    var pie_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 3, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 1, .end_point_id = 3, .is_construction = 0 },
    };
    var pie_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 2,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var pie_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var pie_count: u32 = 0;
    const pie_st = cad.cad_sketch_extract_regions(
        &pie_lines,
        3,
        &pie_arcs,
        1,
        &pie_regions,
        &pie_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, pie_st);
    try testing.expectEqual(@as(u32, 2), pie_count);
    try testing.expect(pie_regions != null);
    if (pie_regions) |r| {
        const segment = std.math.pi / 4.0 - 0.5;
        var segments: usize = 0;
        var triangles: usize = 0;
        var face: usize = 0;
        while (face < 2) : (face += 1) {
            if (@abs(r[face].area - segment) < 1e-8) segments += 1;
            if (@abs(r[face].area - 0.5) < 1e-8) triangles += 1;
        }
        try testing.expectEqual(@as(usize, 1), segments);
        try testing.expectEqual(@as(usize, 1), triangles);
        cad.cad_sketch_regions_free(pie_regions);
    }

    var long_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 2, .y = -1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = -1, .y = 2, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&long_pts);
    var long_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
    };
    var long_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 2,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var long_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var long_count: u32 = 0;
    const long_st = cad.cad_sketch_extract_regions(
        &long_lines,
        1,
        &long_arcs,
        1,
        &long_regions,
        &long_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, long_st);
    try testing.expectEqual(@as(u32, 1), long_count);
    try testing.expect(long_regions != null);
    if (long_regions) |r| {
        try testing.expect(@abs(r[0].area - (std.math.pi / 4.0 - 0.5)) < 1e-8);
        cad.cad_sketch_regions_free(long_regions);
    }

    var span_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 2, .y = -1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0.5, .y = 0.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = -1, .y = 2, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&span_pts);
    var span_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 5, .end_point_id = 6, .is_construction = 0 },
    };
    var span_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 2,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var span_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var span_count: u32 = 0;
    const span_st = cad.cad_sketch_extract_regions(
        &span_lines,
        2,
        &span_arcs,
        1,
        &span_regions,
        &span_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, span_st);
    try testing.expectEqual(@as(u32, 1), span_count);
    try testing.expect(span_regions != null);
    if (span_regions) |r| {
        try testing.expect(@abs(r[0].area - (std.math.pi / 4.0 - 0.5)) < 1e-8);
        cad.cad_sketch_regions_free(span_regions);
    }

    var round3_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&round3_pts);
    var round3_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 2,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 1,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var round3_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var round3_count: u32 = 0;
    const round3_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &round3_arcs,
        3,
        &round3_regions,
        &round3_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, round3_st);
    try testing.expectEqual(@as(u32, 1), round3_count);
    try testing.expect(round3_regions != null);
    if (round3_regions) |r| {
        try testing.expect(@abs(r[0].area - (0.5 * (std.math.pi - @sqrt(3.0)))) < 1e-8);
        cad.cad_sketch_regions_free(round3_regions);
    }

    var lens_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&lens_pts);
    var lens_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var lens_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var lens_count: u32 = 0;
    const lens_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &lens_arcs,
        2,
        &lens_regions,
        &lens_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, lens_st);
    try testing.expectEqual(@as(u32, 1), lens_count);
    try testing.expect(lens_regions != null);
    if (lens_regions) |r| {
        try testing.expect(@abs(r[0].area - (2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0)) < 1e-8);
        cad.cad_sketch_regions_free(lens_regions);
    }

    var roundsq_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 2, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&roundsq_pts);
    var roundsq_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 5, .end_point_id = 1, .is_construction = 0 },
    };
    var roundsq_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 6,
            .start_point_id = 2,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var roundsq_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var roundsq_count: u32 = 0;
    const roundsq_st = cad.cad_sketch_extract_regions(
        &roundsq_lines,
        4,
        &roundsq_arcs,
        1,
        &roundsq_regions,
        &roundsq_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, roundsq_st);
    try testing.expectEqual(@as(u32, 1), roundsq_count);
    try testing.expect(roundsq_regions != null);
    if (roundsq_regions) |r| {
        try testing.expect(@abs(r[0].area - (3.0 + std.math.pi / 4.0)) < 1e-8);
        cad.cad_sketch_regions_free(roundsq_regions);
    }

    var twornd_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 2, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0, .y = 3, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&twornd_pts);
    var twornd_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 5, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 7, .end_point_id = 8, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 8, .end_point_id = 1, .is_construction = 0 },
    };
    var twornd_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var twornd_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twornd_count: u32 = 0;
    const twornd_st = cad.cad_sketch_extract_regions(
        &twornd_lines,
        4,
        &twornd_arcs,
        2,
        &twornd_regions,
        &twornd_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twornd_st);
    try testing.expectEqual(@as(u32, 1), twornd_count);
    try testing.expect(twornd_regions != null);
    if (twornd_regions) |r| {
        try testing.expect(@abs(r[0].area - (7.0 + std.math.pi / 2.0)) < 1e-8);
        cad.cad_sketch_regions_free(twornd_regions);
    }

    var threernd_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 3, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 4, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 4, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 3, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 0, .y = 4, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&threernd_pts);
    var threernd_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 5, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 8, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 10, .end_point_id = 1, .is_construction = 0 },
    };
    var threernd_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var threernd_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var threernd_count: u32 = 0;
    const threernd_st = cad.cad_sketch_extract_regions(
        &threernd_lines,
        4,
        &threernd_arcs,
        3,
        &threernd_regions,
        &threernd_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, threernd_st);
    try testing.expectEqual(@as(u32, 1), threernd_count);
    try testing.expect(threernd_regions != null);
    if (threernd_regions) |r| {
        try testing.expect(@abs(r[0].area - (13.0 + 3.0 * std.math.pi / 4.0)) < 1e-8);
        cad.cad_sketch_regions_free(threernd_regions);
    }

    var fourrnd_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 3, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 4, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 4, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 3, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 1, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&fourrnd_pts);
    var fourrnd_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 5, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 8, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 11, .end_point_id = 1, .is_construction = 0 },
    };
    var fourrnd_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 11,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var fourrnd_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fourrnd_count: u32 = 0;
    const fourrnd_st = cad.cad_sketch_extract_regions(
        &fourrnd_lines,
        4,
        &fourrnd_arcs,
        4,
        &fourrnd_regions,
        &fourrnd_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fourrnd_st);
    try testing.expectEqual(@as(u32, 1), fourrnd_count);
    try testing.expect(fourrnd_regions != null);
    if (fourrnd_regions) |r| {
        try testing.expect(@abs(r[0].area - (12.0 + std.math.pi)) < 1e-8);
        cad.cad_sketch_regions_free(fourrnd_regions);
    }

    var fivernd_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 3, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 4, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 4, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 3, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 1, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 1.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 2.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&fivernd_pts);
    var fivernd_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 13, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 14, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 5, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 8, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 11, .end_point_id = 1, .is_construction = 0 },
    };
    var fivernd_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 11,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 15,
            .start_point_id = 13,
            .end_point_id = 14,
            .radius = 0.5,
            .is_construction = 0,
        },
    };
    var fivernd_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fivernd_count: u32 = 0;
    const fivernd_st = cad.cad_sketch_extract_regions(
        &fivernd_lines,
        5,
        &fivernd_arcs,
        5,
        &fivernd_regions,
        &fivernd_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fivernd_st);
    try testing.expectEqual(@as(u32, 1), fivernd_count);
    try testing.expect(fivernd_regions != null);
    if (fivernd_regions) |r| {
        try testing.expect(@abs(r[0].area - (12.0 + std.math.pi + std.math.pi / 8.0)) < 1e-8);
        cad.cad_sketch_regions_free(fivernd_regions);
    }

    var sixrnd_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 3, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 4, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 4, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 3, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 1, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 1.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 2.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 2.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 1.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 2, .y = 4, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&sixrnd_pts);
    var sixrnd_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 13, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 14, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 5, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 8, .end_point_id = 16, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 17, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 6, .start_point_id = 11, .end_point_id = 1, .is_construction = 0 },
    };
    var sixrnd_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 11,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 15,
            .start_point_id = 13,
            .end_point_id = 14,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 18,
            .start_point_id = 16,
            .end_point_id = 17,
            .radius = 0.5,
            .is_construction = 0,
        },
    };
    var sixrnd_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixrnd_count: u32 = 0;
    const sixrnd_st = cad.cad_sketch_extract_regions(
        &sixrnd_lines,
        6,
        &sixrnd_arcs,
        6,
        &sixrnd_regions,
        &sixrnd_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixrnd_st);
    try testing.expectEqual(@as(u32, 1), sixrnd_count);
    try testing.expect(sixrnd_regions != null);
    if (sixrnd_regions) |r| {
        try testing.expect(@abs(r[0].area - (12.0 + std.math.pi + std.math.pi / 4.0)) < 1e-8);
        cad.cad_sketch_regions_free(sixrnd_regions);
    }

    var sevenrnd_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 3, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 4, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 4, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 3, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 1, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 1.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 2.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 2.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 1.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 2, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 0, .y = 2, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&sevenrnd_pts);
    var sevenrnd_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 13, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 14, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 5, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 8, .end_point_id = 16, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 17, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 6, .start_point_id = 11, .end_point_id = 19, .is_construction = 0 },
        .{ .id = 7, .start_point_id = 20, .end_point_id = 1, .is_construction = 0 },
    };
    var sevenrnd_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 11,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 15,
            .start_point_id = 13,
            .end_point_id = 14,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 18,
            .start_point_id = 16,
            .end_point_id = 17,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 7,
            .center_point_id = 21,
            .start_point_id = 19,
            .end_point_id = 20,
            .radius = 0.5,
            .is_construction = 0,
        },
    };
    var sevenrnd_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sevenrnd_count: u32 = 0;
    const sevenrnd_st = cad.cad_sketch_extract_regions(
        &sevenrnd_lines,
        7,
        &sevenrnd_arcs,
        7,
        &sevenrnd_regions,
        &sevenrnd_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sevenrnd_st);
    try testing.expectEqual(@as(u32, 1), sevenrnd_count);
    try testing.expect(sevenrnd_regions != null);
    if (sevenrnd_regions) |r| {
        try testing.expect(@abs(r[0].area - (12.0 + std.math.pi + 3.0 * std.math.pi / 8.0)) < 1e-8);
        cad.cad_sketch_regions_free(sevenrnd_regions);
    }

    var eightrnd_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 3, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 4, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 4, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 3, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 1, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 1.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 2.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 2.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 1.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 2, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 0, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 4, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 23, .x = 4, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 24, .x = 4, .y = 2, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&eightrnd_pts);
    var eightrnd_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 13, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 14, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 5, .end_point_id = 22, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 23, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 8, .end_point_id = 16, .is_construction = 0 },
        .{ .id = 6, .start_point_id = 17, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 7, .start_point_id = 11, .end_point_id = 19, .is_construction = 0 },
        .{ .id = 8, .start_point_id = 20, .end_point_id = 1, .is_construction = 0 },
    };
    var eightrnd_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 11,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 15,
            .start_point_id = 13,
            .end_point_id = 14,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 18,
            .start_point_id = 16,
            .end_point_id = 17,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 7,
            .center_point_id = 21,
            .start_point_id = 19,
            .end_point_id = 20,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 8,
            .center_point_id = 24,
            .start_point_id = 22,
            .end_point_id = 23,
            .radius = 0.5,
            .is_construction = 0,
        },
    };
    var eightrnd_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightrnd_count: u32 = 0;
    const eightrnd_st = cad.cad_sketch_extract_regions(
        &eightrnd_lines,
        8,
        &eightrnd_arcs,
        8,
        &eightrnd_regions,
        &eightrnd_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightrnd_st);
    try testing.expectEqual(@as(u32, 1), eightrnd_count);
    try testing.expect(eightrnd_regions != null);
    if (eightrnd_regions) |r| {
        try testing.expect(@abs(r[0].area - (12.0 + std.math.pi + std.math.pi / 2.0)) < 1e-8);
        cad.cad_sketch_regions_free(eightrnd_regions);
    }

    var twosq_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 2, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 11, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 12, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 12, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 10, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 11, .y = 1, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&twosq_pts);
    var twosq_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 5, .end_point_id = 1, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 7, .end_point_id = 8, .is_construction = 0 },
        .{ .id = 6, .start_point_id = 9, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 7, .start_point_id = 10, .end_point_id = 11, .is_construction = 0 },
        .{ .id = 8, .start_point_id = 11, .end_point_id = 7, .is_construction = 0 },
    };
    var twosq_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 6,
            .start_point_id = 2,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 12,
            .start_point_id = 8,
            .end_point_id = 9,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var twosq_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twosq_count: u32 = 0;
    const twosq_st = cad.cad_sketch_extract_regions(
        &twosq_lines,
        8,
        &twosq_arcs,
        2,
        &twosq_regions,
        &twosq_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twosq_st);
    try testing.expectEqual(@as(u32, 2), twosq_count);
    try testing.expect(twosq_regions != null);
    if (twosq_regions) |r| {
        try testing.expect(@abs(r[0].area - (3.0 + std.math.pi / 4.0)) < 1e-8);
        try testing.expect(@abs(r[1].area - (3.0 + std.math.pi / 4.0)) < 1e-8);
        cad.cad_sketch_regions_free(twosq_regions);
    }

    var sqlen_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 2, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 11, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 10.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 10.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&sqlen_pts);
    var sqlen_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 5, .end_point_id = 1, .is_construction = 0 },
    };
    var sqlen_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 6,
            .start_point_id = 2,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 7,
            .start_point_id = 9,
            .end_point_id = 10,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 8,
            .start_point_id = 9,
            .end_point_id = 10,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var sqlen_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sqlen_count: u32 = 0;
    const sqlen_st = cad.cad_sketch_extract_regions(
        &sqlen_lines,
        4,
        &sqlen_arcs,
        3,
        &sqlen_regions,
        &sqlen_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sqlen_st);
    try testing.expectEqual(@as(u32, 2), sqlen_count);
    try testing.expect(sqlen_regions != null);
    if (sqlen_regions) |r| {
        const square_area = 3.0 + std.math.pi / 4.0;
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        const first_square = @abs(r[0].area - square_area) < 1e-8;
        const first_lens = @abs(r[0].area - lens_area) < 1e-8;
        const second_square = @abs(r[1].area - square_area) < 1e-8;
        const second_lens = @abs(r[1].area - lens_area) < 1e-8;
        try testing.expect(first_square or first_lens);
        try testing.expect(second_square or second_lens);
        try testing.expect(first_square != second_square);
        cad.cad_sketch_regions_free(sqlen_regions);
    }

    var sqrnd_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 2, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 2, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 11, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 10.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&sqrnd_pts);
    var sqrnd_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 1, .end_point_id = 2, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 3, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 4, .end_point_id = 5, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 5, .end_point_id = 1, .is_construction = 0 },
    };
    var sqrnd_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 6,
            .start_point_id = 2,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 7,
            .start_point_id = 8,
            .end_point_id = 9,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 8,
            .start_point_id = 7,
            .end_point_id = 9,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var sqrnd_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sqrnd_count: u32 = 0;
    const sqrnd_st = cad.cad_sketch_extract_regions(
        &sqrnd_lines,
        4,
        &sqrnd_arcs,
        4,
        &sqrnd_regions,
        &sqrnd_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sqrnd_st);
    try testing.expectEqual(@as(u32, 2), sqrnd_count);
    try testing.expect(sqrnd_regions != null);
    if (sqrnd_regions) |r| {
        const square_area = 3.0 + std.math.pi / 4.0;
        const round_area = 0.5 * (std.math.pi - @sqrt(3.0));
        const first_square = @abs(r[0].area - square_area) < 1e-8;
        const first_round = @abs(r[0].area - round_area) < 1e-8;
        const second_square = @abs(r[1].area - square_area) < 1e-8;
        const second_round = @abs(r[1].area - round_area) < 1e-8;
        try testing.expect(first_square or first_round);
        try testing.expect(second_square or second_round);
        try testing.expect(first_square != second_square);
        cad.cad_sketch_regions_free(sqrnd_regions);
    }

    var twin3_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 11, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 10.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&twin3_pts);
    var twin3_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 2,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 1,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 4,
            .start_point_id = 5,
            .end_point_id = 6,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 5,
            .start_point_id = 4,
            .end_point_id = 6,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var twin3_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twin3_count: u32 = 0;
    const twin3_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twin3_arcs,
        6,
        &twin3_regions,
        &twin3_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twin3_st);
    try testing.expectEqual(@as(u32, 2), twin3_count);
    try testing.expect(twin3_regions != null);
    if (twin3_regions) |r| {
        const round_area = 0.5 * (std.math.pi - @sqrt(3.0));
        try testing.expect(@abs(r[0].area - round_area) < 1e-8);
        try testing.expect(@abs(r[1].area - round_area) < 1e-8);
        cad.cad_sketch_regions_free(twin3_regions);
    }

    var twinlens_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 11, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 10.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 10.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&twinlens_pts);
    var twinlens_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 5,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 6,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var twinlens_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twinlens_count: u32 = 0;
    const twinlens_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twinlens_arcs,
        4,
        &twinlens_regions,
        &twinlens_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twinlens_st);
    try testing.expectEqual(@as(u32, 2), twinlens_count);
    try testing.expect(twinlens_regions != null);
    if (twinlens_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        try testing.expect(@abs(r[0].area - lens_area) < 1e-8);
        try testing.expect(@abs(r[1].area - lens_area) < 1e-8);
        cad.cad_sketch_regions_free(twinlens_regions);
    }

    var lenrnd_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 11, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 10.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&lenrnd_pts);
    var lenrnd_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 5,
            .start_point_id = 6,
            .end_point_id = 7,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 6,
            .start_point_id = 5,
            .end_point_id = 7,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 7,
            .start_point_id = 5,
            .end_point_id = 6,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var lenrnd_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var lenrnd_count: u32 = 0;
    const lenrnd_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &lenrnd_arcs,
        5,
        &lenrnd_regions,
        &lenrnd_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, lenrnd_st);
    try testing.expectEqual(@as(u32, 2), lenrnd_count);
    try testing.expect(lenrnd_regions != null);
    if (lenrnd_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        const round_area = 0.5 * (std.math.pi - @sqrt(3.0));
        const first_lens = @abs(r[0].area - lens_area) < 1e-8;
        const first_round = @abs(r[0].area - round_area) < 1e-8;
        const second_lens = @abs(r[1].area - lens_area) < 1e-8;
        const second_round = @abs(r[1].area - round_area) < 1e-8;
        try testing.expect(first_lens or first_round);
        try testing.expect(second_lens or second_round);
        try testing.expect(first_lens != second_lens);
        cad.cad_sketch_regions_free(lenrnd_regions);
    }

    var threelens_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 11, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 10.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 10.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 20, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 21, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 20.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 20.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&threelens_pts);
    var threelens_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 5,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 6,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 9,
            .start_point_id = 11,
            .end_point_id = 12,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 10,
            .start_point_id = 11,
            .end_point_id = 12,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var threelens_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var threelens_count: u32 = 0;
    const threelens_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &threelens_arcs,
        6,
        &threelens_regions,
        &threelens_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, threelens_st);
    try testing.expectEqual(@as(u32, 3), threelens_count);
    try testing.expect(threelens_regions != null);
    if (threelens_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        try testing.expect(@abs(r[0].area - lens_area) < 1e-8);
        try testing.expect(@abs(r[1].area - lens_area) < 1e-8);
        try testing.expect(@abs(r[2].area - lens_area) < 1e-8);
        cad.cad_sketch_regions_free(threelens_regions);
    }

    var three3_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 11, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 10.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 20, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 21, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 20.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&three3_pts);
    var three3_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 2,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 1,
            .end_point_id = 3,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 4,
            .start_point_id = 5,
            .end_point_id = 6,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 5,
            .start_point_id = 4,
            .end_point_id = 6,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 7,
            .center_point_id = 7,
            .start_point_id = 8,
            .end_point_id = 9,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 8,
            .center_point_id = 8,
            .start_point_id = 7,
            .end_point_id = 9,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 9,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var three3_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var three3_count: u32 = 0;
    const three3_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &three3_arcs,
        9,
        &three3_regions,
        &three3_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, three3_st);
    try testing.expectEqual(@as(u32, 3), three3_count);
    try testing.expect(three3_regions != null);
    if (three3_regions) |r| {
        const round_area = 0.5 * (std.math.pi - @sqrt(3.0));
        try testing.expect(@abs(r[0].area - round_area) < 1e-8);
        try testing.expect(@abs(r[1].area - round_area) < 1e-8);
        try testing.expect(@abs(r[2].area - round_area) < 1e-8);
        cad.cad_sketch_regions_free(three3_regions);
    }

    var chainlens_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 3, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 4, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 4, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 3, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 1, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 1.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 2.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 20, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 21, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 20.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 20.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&chainlens_pts);
    var chainlens_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 13, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 14, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 5, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 8, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 11, .end_point_id = 1, .is_construction = 0 },
    };
    var chainlens_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 11,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 15,
            .start_point_id = 13,
            .end_point_id = 14,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 16,
            .start_point_id = 18,
            .end_point_id = 19,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 7,
            .center_point_id = 17,
            .start_point_id = 18,
            .end_point_id = 19,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var chainlens_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var chainlens_count: u32 = 0;
    const chainlens_st = cad.cad_sketch_extract_regions(
        &chainlens_lines,
        5,
        &chainlens_arcs,
        7,
        &chainlens_regions,
        &chainlens_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, chainlens_st);
    try testing.expectEqual(@as(u32, 2), chainlens_count);
    try testing.expect(chainlens_regions != null);
    if (chainlens_regions) |r| {
        const chain_area = 12.0 + std.math.pi + std.math.pi / 8.0;
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        const first_chain = @abs(r[0].area - chain_area) < 1e-8;
        const first_lens = @abs(r[0].area - lens_area) < 1e-8;
        const second_chain = @abs(r[1].area - chain_area) < 1e-8;
        const second_lens = @abs(r[1].area - lens_area) < 1e-8;
        try testing.expect(first_chain or first_lens);
        try testing.expect(second_chain or second_lens);
        try testing.expect(first_chain != second_chain);
        cad.cad_sketch_regions_free(chainlens_regions);
    }

    var eightlens_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 3, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 4, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 4, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 3, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 1, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 1.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 2.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 2.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 1.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 2, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 0, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 4, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 23, .x = 4, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 24, .x = 4, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 25, .x = 20, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 26, .x = 21, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 27, .x = 20.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 28, .x = 20.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&eightlens_pts);
    var eightlens_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 13, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 14, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 5, .end_point_id = 22, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 23, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 8, .end_point_id = 16, .is_construction = 0 },
        .{ .id = 6, .start_point_id = 17, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 7, .start_point_id = 11, .end_point_id = 19, .is_construction = 0 },
        .{ .id = 8, .start_point_id = 20, .end_point_id = 1, .is_construction = 0 },
    };
    var eightlens_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 11,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 15,
            .start_point_id = 13,
            .end_point_id = 14,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 18,
            .start_point_id = 16,
            .end_point_id = 17,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 7,
            .center_point_id = 21,
            .start_point_id = 19,
            .end_point_id = 20,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 8,
            .center_point_id = 24,
            .start_point_id = 22,
            .end_point_id = 23,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 9,
            .center_point_id = 25,
            .start_point_id = 27,
            .end_point_id = 28,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 10,
            .center_point_id = 26,
            .start_point_id = 27,
            .end_point_id = 28,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var eightlens_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightlens_count: u32 = 0;
    const eightlens_st = cad.cad_sketch_extract_regions(
        &eightlens_lines,
        8,
        &eightlens_arcs,
        10,
        &eightlens_regions,
        &eightlens_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightlens_st);
    try testing.expectEqual(@as(u32, 2), eightlens_count);
    try testing.expect(eightlens_regions != null);
    if (eightlens_regions) |r| {
        const chain_area = 12.0 + std.math.pi + std.math.pi / 2.0;
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        const first_chain = @abs(r[0].area - chain_area) < 1e-8;
        const first_lens = @abs(r[0].area - lens_area) < 1e-8;
        const second_chain = @abs(r[1].area - chain_area) < 1e-8;
        const second_lens = @abs(r[1].area - lens_area) < 1e-8;
        try testing.expect(first_chain or first_lens);
        try testing.expect(second_chain or second_lens);
        try testing.expect(first_chain != second_chain);
        cad.cad_sketch_regions_free(eightlens_regions);
    }

    var eight3_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 3, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 4, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 4, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 3, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 1, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 1.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 2.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 2.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 1.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 2, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 0, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 4, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 23, .x = 4, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 24, .x = 4, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 25, .x = 20, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 26, .x = 21, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 27, .x = 20.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&eight3_pts);
    var eight3_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 13, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 14, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 5, .end_point_id = 22, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 23, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 8, .end_point_id = 16, .is_construction = 0 },
        .{ .id = 6, .start_point_id = 17, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 7, .start_point_id = 11, .end_point_id = 19, .is_construction = 0 },
        .{ .id = 8, .start_point_id = 20, .end_point_id = 1, .is_construction = 0 },
    };
    var eight3_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 11,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 15,
            .start_point_id = 13,
            .end_point_id = 14,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 18,
            .start_point_id = 16,
            .end_point_id = 17,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 7,
            .center_point_id = 21,
            .start_point_id = 19,
            .end_point_id = 20,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 8,
            .center_point_id = 24,
            .start_point_id = 22,
            .end_point_id = 23,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 9,
            .center_point_id = 25,
            .start_point_id = 26,
            .end_point_id = 27,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 10,
            .center_point_id = 26,
            .start_point_id = 25,
            .end_point_id = 27,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 11,
            .center_point_id = 27,
            .start_point_id = 25,
            .end_point_id = 26,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var eight3_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eight3_count: u32 = 0;
    const eight3_st = cad.cad_sketch_extract_regions(
        &eight3_lines,
        8,
        &eight3_arcs,
        11,
        &eight3_regions,
        &eight3_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eight3_st);
    try testing.expectEqual(@as(u32, 2), eight3_count);
    try testing.expect(eight3_regions != null);
    if (eight3_regions) |r| {
        const chain_area = 12.0 + std.math.pi + std.math.pi / 2.0;
        const round_area = 0.5 * (std.math.pi - @sqrt(3.0));
        const first_chain = @abs(r[0].area - chain_area) < 1e-8;
        const first_round = @abs(r[0].area - round_area) < 1e-8;
        const second_chain = @abs(r[1].area - chain_area) < 1e-8;
        const second_round = @abs(r[1].area - round_area) < 1e-8;
        try testing.expect(first_chain or first_round);
        try testing.expect(second_chain or second_round);
        try testing.expect(first_chain != second_chain);
        cad.cad_sketch_regions_free(eight3_regions);
    }

    var eight2l_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 3, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 4, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 4, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 3, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 1, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 1.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 2.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 2.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 1.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 2, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 0, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 4, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 23, .x = 4, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 24, .x = 4, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 25, .x = 20, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 26, .x = 21, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 27, .x = 20.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 28, .x = 20.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 29, .x = 30, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 30, .x = 31, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 31, .x = 30.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 32, .x = 30.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&eight2l_pts);
    var eight2l_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 13, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 14, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 5, .end_point_id = 22, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 23, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 8, .end_point_id = 16, .is_construction = 0 },
        .{ .id = 6, .start_point_id = 17, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 7, .start_point_id = 11, .end_point_id = 19, .is_construction = 0 },
        .{ .id = 8, .start_point_id = 20, .end_point_id = 1, .is_construction = 0 },
    };
    var eight2l_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 11,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 15,
            .start_point_id = 13,
            .end_point_id = 14,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 18,
            .start_point_id = 16,
            .end_point_id = 17,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 7,
            .center_point_id = 21,
            .start_point_id = 19,
            .end_point_id = 20,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 8,
            .center_point_id = 24,
            .start_point_id = 22,
            .end_point_id = 23,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 9,
            .center_point_id = 25,
            .start_point_id = 27,
            .end_point_id = 28,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 10,
            .center_point_id = 26,
            .start_point_id = 27,
            .end_point_id = 28,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 11,
            .center_point_id = 29,
            .start_point_id = 31,
            .end_point_id = 32,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 12,
            .center_point_id = 30,
            .start_point_id = 31,
            .end_point_id = 32,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var eight2l_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eight2l_count: u32 = 0;
    const eight2l_st = cad.cad_sketch_extract_regions(
        &eight2l_lines,
        8,
        &eight2l_arcs,
        12,
        &eight2l_regions,
        &eight2l_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eight2l_st);
    try testing.expectEqual(@as(u32, 3), eight2l_count);
    try testing.expect(eight2l_regions != null);
    if (eight2l_regions) |r| {
        const chain_area = 12.0 + std.math.pi + std.math.pi / 2.0;
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var saw_chain: u32 = 0;
        var saw_lens: u32 = 0;
        var slot: u32 = 0;
        while (slot < 3) : (slot += 1) {
            if (@abs(r[slot].area - chain_area) < 1e-8) saw_chain += 1;
            if (@abs(r[slot].area - lens_area) < 1e-8) saw_lens += 1;
        }
        try testing.expectEqual(@as(u32, 1), saw_chain);
        try testing.expectEqual(@as(u32, 2), saw_lens);
        cad.cad_sketch_regions_free(eight2l_regions);
    }

    var eight3l_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 1, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 3, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 4, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 3, .y = 1, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 4, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 3, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 3, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 1, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 1.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 2.5, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 2, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 2.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 1.5, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 2, .y = 4, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 0, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 4, .y = 1.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 23, .x = 4, .y = 2.5, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 24, .x = 4, .y = 2, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 25, .x = 20, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 26, .x = 21, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 27, .x = 20.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 28, .x = 20.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 29, .x = 30, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 30, .x = 31, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 31, .x = 30.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 32, .x = 30.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 33, .x = 40, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 34, .x = 41, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 35, .x = 40.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 36, .x = 40.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&eight3l_pts);
    var eight3l_lines = [_]cad.c_abi.CadSketchLine2D{
        .{ .id = 1, .start_point_id = 2, .end_point_id = 13, .is_construction = 0 },
        .{ .id = 2, .start_point_id = 14, .end_point_id = 4, .is_construction = 0 },
        .{ .id = 3, .start_point_id = 5, .end_point_id = 22, .is_construction = 0 },
        .{ .id = 4, .start_point_id = 23, .end_point_id = 7, .is_construction = 0 },
        .{ .id = 5, .start_point_id = 8, .end_point_id = 16, .is_construction = 0 },
        .{ .id = 6, .start_point_id = 17, .end_point_id = 10, .is_construction = 0 },
        .{ .id = 7, .start_point_id = 11, .end_point_id = 19, .is_construction = 0 },
        .{ .id = 8, .start_point_id = 20, .end_point_id = 1, .is_construction = 0 },
    };
    var eight3l_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 3,
            .start_point_id = 1,
            .end_point_id = 2,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 6,
            .start_point_id = 4,
            .end_point_id = 5,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 11,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 15,
            .start_point_id = 13,
            .end_point_id = 14,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 18,
            .start_point_id = 16,
            .end_point_id = 17,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 7,
            .center_point_id = 21,
            .start_point_id = 19,
            .end_point_id = 20,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 8,
            .center_point_id = 24,
            .start_point_id = 22,
            .end_point_id = 23,
            .radius = 0.5,
            .is_construction = 0,
        },
        .{
            .id = 9,
            .center_point_id = 25,
            .start_point_id = 27,
            .end_point_id = 28,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 10,
            .center_point_id = 26,
            .start_point_id = 27,
            .end_point_id = 28,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 11,
            .center_point_id = 29,
            .start_point_id = 31,
            .end_point_id = 32,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 12,
            .center_point_id = 30,
            .start_point_id = 31,
            .end_point_id = 32,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 13,
            .center_point_id = 33,
            .start_point_id = 35,
            .end_point_id = 36,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 14,
            .center_point_id = 34,
            .start_point_id = 35,
            .end_point_id = 36,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var eight3l_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eight3l_count: u32 = 0;
    const eight3l_st = cad.cad_sketch_extract_regions(
        &eight3l_lines,
        8,
        &eight3l_arcs,
        14,
        &eight3l_regions,
        &eight3l_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eight3l_st);
    try testing.expectEqual(@as(u32, 4), eight3l_count);
    try testing.expect(eight3l_regions != null);
    if (eight3l_regions) |r| {
        const chain_area = 12.0 + std.math.pi + std.math.pi / 2.0;
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eight3l_chain: u32 = 0;
        var eight3l_lens: u32 = 0;
        var eight3l_slot: u32 = 0;
        while (eight3l_slot < 4) : (eight3l_slot += 1) {
            if (@abs(r[eight3l_slot].area - chain_area) < 1e-8) eight3l_chain += 1;
            if (@abs(r[eight3l_slot].area - lens_area) < 1e-8) eight3l_lens += 1;
        }
        try testing.expectEqual(@as(u32, 1), eight3l_chain);
        try testing.expectEqual(@as(u32, 3), eight3l_lens);
        cad.cad_sketch_regions_free(eight3l_regions);
    }

    var fourlens_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 10, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 11, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 10.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 10.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 20, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 21, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 20.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 20.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 30, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 31, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 30.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 30.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&fourlens_pts);
    var fourlens_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 5,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 6,
            .start_point_id = 7,
            .end_point_id = 8,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 9,
            .start_point_id = 11,
            .end_point_id = 12,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 10,
            .start_point_id = 11,
            .end_point_id = 12,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 7,
            .center_point_id = 13,
            .start_point_id = 15,
            .end_point_id = 16,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 8,
            .center_point_id = 14,
            .start_point_id = 15,
            .end_point_id = 16,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var fourlens_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fourlens_count: u32 = 0;
    const fourlens_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fourlens_arcs,
        8,
        &fourlens_regions,
        &fourlens_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fourlens_st);
    try testing.expectEqual(@as(u32, 4), fourlens_count);
    try testing.expect(fourlens_regions != null);
    if (fourlens_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        try testing.expect(@abs(r[0].area - lens_area) < 1e-8);
        try testing.expect(@abs(r[1].area - lens_area) < 1e-8);
        try testing.expect(@abs(r[2].area - lens_area) < 1e-8);
        try testing.expect(@abs(r[3].area - lens_area) < 1e-8);
        cad.cad_sketch_regions_free(fourlens_regions);
    }

    var joinlens_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 3.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&joinlens_pts);
    var joinlens_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 5,
            .start_point_id = 3,
            .end_point_id = 7,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 6,
            .start_point_id = 3,
            .end_point_id = 7,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var joinlens_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var joinlens_count: u32 = 0;
    const joinlens_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &joinlens_arcs,
        4,
        &joinlens_regions,
        &joinlens_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, joinlens_st);
    try testing.expectEqual(@as(u32, 2), joinlens_count);
    try testing.expect(joinlens_regions != null);
    if (joinlens_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        try testing.expect(@abs(r[0].area - lens_area) < 1e-8);
        try testing.expect(@abs(r[1].area - lens_area) < 1e-8);
        cad.cad_sketch_regions_free(joinlens_regions);
    }

    var trilens_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 3.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 1, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 0.5, .y = 5.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&trilens_pts);
    var trilens_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 5,
            .start_point_id = 3,
            .end_point_id = 7,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 6,
            .start_point_id = 3,
            .end_point_id = 7,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 8,
            .start_point_id = 7,
            .end_point_id = 10,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 10,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var trilens_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var trilens_count: u32 = 0;
    const trilens_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &trilens_arcs,
        6,
        &trilens_regions,
        &trilens_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, trilens_st);
    try testing.expectEqual(@as(u32, 3), trilens_count);
    try testing.expect(trilens_regions != null);
    if (trilens_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        try testing.expect(@abs(r[0].area - lens_area) < 1e-8);
        try testing.expect(@abs(r[1].area - lens_area) < 1e-8);
        try testing.expect(@abs(r[2].area - lens_area) < 1e-8);
        cad.cad_sketch_regions_free(trilens_regions);
    }

    var fourchain_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 3.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 1, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 0.5, .y = 5.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 0.5, .y = 7.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&fourchain_pts);
    var fourchain_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 5,
            .start_point_id = 3,
            .end_point_id = 7,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 6,
            .start_point_id = 3,
            .end_point_id = 7,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 8,
            .start_point_id = 7,
            .end_point_id = 10,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 10,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 7,
            .center_point_id = 11,
            .start_point_id = 10,
            .end_point_id = 13,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 8,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 13,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var fourchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fourchain_count: u32 = 0;
    const fourchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fourchain_arcs,
        8,
        &fourchain_regions,
        &fourchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fourchain_st);
    try testing.expectEqual(@as(u32, 4), fourchain_count);
    try testing.expect(fourchain_regions != null);
    if (fourchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        try testing.expect(@abs(r[0].area - lens_area) < 1e-8);
        try testing.expect(@abs(r[1].area - lens_area) < 1e-8);
        try testing.expect(@abs(r[2].area - lens_area) < 1e-8);
        try testing.expect(@abs(r[3].area - lens_area) < 1e-8);
        cad.cad_sketch_regions_free(fourchain_regions);
    }

    var fivechain_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 3.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 1, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 0.5, .y = 5.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 0.5, .y = 7.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 0, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 1, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 0.5, .y = 9.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&fivechain_pts);
    var fivechain_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 5,
            .start_point_id = 3,
            .end_point_id = 7,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 6,
            .start_point_id = 3,
            .end_point_id = 7,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 8,
            .start_point_id = 7,
            .end_point_id = 10,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 10,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 7,
            .center_point_id = 11,
            .start_point_id = 10,
            .end_point_id = 13,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 8,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 13,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 9,
            .center_point_id = 14,
            .start_point_id = 13,
            .end_point_id = 16,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 10,
            .center_point_id = 15,
            .start_point_id = 13,
            .end_point_id = 16,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var fivechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fivechain_count: u32 = 0;
    const fivechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fivechain_arcs,
        10,
        &fivechain_regions,
        &fivechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fivechain_st);
    try testing.expectEqual(@as(u32, 5), fivechain_count);
    try testing.expect(fivechain_regions != null);
    if (fivechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fivechain_slot: u32 = 0;
        while (fivechain_slot < 5) : (fivechain_slot += 1) {
            try testing.expect(@abs(r[fivechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fivechain_regions);
    }

    var sixchain_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 3.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 1, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 0.5, .y = 5.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 0.5, .y = 7.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 0, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 1, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 0.5, .y = 9.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 0, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 1, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0.5, .y = 11.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&sixchain_pts);
    var sixchain_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{
            .id = 1,
            .center_point_id = 1,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 2,
            .center_point_id = 2,
            .start_point_id = 3,
            .end_point_id = 4,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 3,
            .center_point_id = 5,
            .start_point_id = 3,
            .end_point_id = 7,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 4,
            .center_point_id = 6,
            .start_point_id = 3,
            .end_point_id = 7,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 5,
            .center_point_id = 8,
            .start_point_id = 7,
            .end_point_id = 10,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 6,
            .center_point_id = 9,
            .start_point_id = 7,
            .end_point_id = 10,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 7,
            .center_point_id = 11,
            .start_point_id = 10,
            .end_point_id = 13,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 8,
            .center_point_id = 12,
            .start_point_id = 10,
            .end_point_id = 13,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 9,
            .center_point_id = 14,
            .start_point_id = 13,
            .end_point_id = 16,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 10,
            .center_point_id = 15,
            .start_point_id = 13,
            .end_point_id = 16,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 11,
            .center_point_id = 17,
            .start_point_id = 16,
            .end_point_id = 19,
            .radius = 1,
            .is_construction = 0,
        },
        .{
            .id = 12,
            .center_point_id = 18,
            .start_point_id = 16,
            .end_point_id = 19,
            .radius = 1,
            .is_construction = 0,
        },
    };
    var sixchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixchain_count: u32 = 0;
    const sixchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sixchain_arcs,
        12,
        &sixchain_regions,
        &sixchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixchain_st);
    try testing.expectEqual(@as(u32, 6), sixchain_count);
    try testing.expect(sixchain_regions != null);
    if (sixchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sixchain_slot: u32 = 0;
        while (sixchain_slot < 6) : (sixchain_slot += 1) {
            try testing.expect(@abs(r[sixchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sixchain_regions);
    }

    var sevenchain_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 3.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 1, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 0.5, .y = 5.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 0.5, .y = 7.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 0, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 1, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 0.5, .y = 9.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 0, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 1, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0.5, .y = 11.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 1, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 0.5, .y = 13.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&sevenchain_pts);
    var sevenchain_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{ .id = 1, .center_point_id = 1, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 2, .center_point_id = 2, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 3, .center_point_id = 5, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 4, .center_point_id = 6, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 5, .center_point_id = 8, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 6, .center_point_id = 9, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 7, .center_point_id = 11, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 8, .center_point_id = 12, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 9, .center_point_id = 14, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 10, .center_point_id = 15, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 11, .center_point_id = 17, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 12, .center_point_id = 18, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 13, .center_point_id = 20, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 14, .center_point_id = 21, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
    };
    var sevenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sevenchain_count: u32 = 0;
    const sevenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sevenchain_arcs,
        14,
        &sevenchain_regions,
        &sevenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sevenchain_st);
    try testing.expectEqual(@as(u32, 7), sevenchain_count);
    try testing.expect(sevenchain_regions != null);
    if (sevenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sevenchain_slot: u32 = 0;
        while (sevenchain_slot < 7) : (sevenchain_slot += 1) {
            try testing.expect(@abs(r[sevenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sevenchain_regions);
    }

    var eightchain_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 3.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 1, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 0.5, .y = 5.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 0.5, .y = 7.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 0, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 1, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 0.5, .y = 9.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 0, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 1, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0.5, .y = 11.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 1, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 0.5, .y = 13.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 23, .x = 0, .y = 7.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 24, .x = 1, .y = 7.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 25, .x = 0.5, .y = 15.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&eightchain_pts);
    var eightchain_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{ .id = 1, .center_point_id = 1, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 2, .center_point_id = 2, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 3, .center_point_id = 5, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 4, .center_point_id = 6, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 5, .center_point_id = 8, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 6, .center_point_id = 9, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 7, .center_point_id = 11, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 8, .center_point_id = 12, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 9, .center_point_id = 14, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 10, .center_point_id = 15, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 11, .center_point_id = 17, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 12, .center_point_id = 18, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 13, .center_point_id = 20, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 14, .center_point_id = 21, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 15, .center_point_id = 23, .start_point_id = 22, .end_point_id = 25, .radius = 1, .is_construction = 0 },
        .{ .id = 16, .center_point_id = 24, .start_point_id = 22, .end_point_id = 25, .radius = 1, .is_construction = 0 },
    };
    var eightchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightchain_count: u32 = 0;
    const eightchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &eightchain_arcs,
        16,
        &eightchain_regions,
        &eightchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightchain_st);
    try testing.expectEqual(@as(u32, 8), eightchain_count);
    try testing.expect(eightchain_regions != null);
    if (eightchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eightchain_slot: u32 = 0;
        while (eightchain_slot < 8) : (eightchain_slot += 1) {
            try testing.expect(@abs(r[eightchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(eightchain_regions);
    }

    var ninechain_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 3.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 1, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 0.5, .y = 5.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 0.5, .y = 7.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 0, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 1, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 0.5, .y = 9.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 0, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 1, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0.5, .y = 11.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 1, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 0.5, .y = 13.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 23, .x = 0, .y = 7.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 24, .x = 1, .y = 7.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 25, .x = 0.5, .y = 15.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 26, .x = 0, .y = 8.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 27, .x = 1, .y = 8.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 28, .x = 0.5, .y = 17.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&ninechain_pts);
    var ninechain_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{ .id = 1, .center_point_id = 1, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 2, .center_point_id = 2, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 3, .center_point_id = 5, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 4, .center_point_id = 6, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 5, .center_point_id = 8, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 6, .center_point_id = 9, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 7, .center_point_id = 11, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 8, .center_point_id = 12, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 9, .center_point_id = 14, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 10, .center_point_id = 15, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 11, .center_point_id = 17, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 12, .center_point_id = 18, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 13, .center_point_id = 20, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 14, .center_point_id = 21, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 15, .center_point_id = 23, .start_point_id = 22, .end_point_id = 25, .radius = 1, .is_construction = 0 },
        .{ .id = 16, .center_point_id = 24, .start_point_id = 22, .end_point_id = 25, .radius = 1, .is_construction = 0 },
        .{ .id = 17, .center_point_id = 26, .start_point_id = 25, .end_point_id = 28, .radius = 1, .is_construction = 0 },
        .{ .id = 18, .center_point_id = 27, .start_point_id = 25, .end_point_id = 28, .radius = 1, .is_construction = 0 },
    };
    var ninechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var ninechain_count: u32 = 0;
    const ninechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &ninechain_arcs,
        18,
        &ninechain_regions,
        &ninechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, ninechain_st);
    try testing.expectEqual(@as(u32, 9), ninechain_count);
    try testing.expect(ninechain_regions != null);
    if (ninechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var ninechain_slot: u32 = 0;
        while (ninechain_slot < 9) : (ninechain_slot += 1) {
            try testing.expect(@abs(r[ninechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(ninechain_regions);
    }

    var tenchain_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 3.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 1, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 0.5, .y = 5.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 0.5, .y = 7.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 0, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 1, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 0.5, .y = 9.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 0, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 1, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0.5, .y = 11.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 1, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 0.5, .y = 13.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 23, .x = 0, .y = 7.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 24, .x = 1, .y = 7.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 25, .x = 0.5, .y = 15.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 26, .x = 0, .y = 8.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 27, .x = 1, .y = 8.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 28, .x = 0.5, .y = 17.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 29, .x = 0, .y = 9.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 30, .x = 1, .y = 9.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 31, .x = 0.5, .y = 19.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&tenchain_pts);
    var tenchain_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{ .id = 1, .center_point_id = 1, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 2, .center_point_id = 2, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 3, .center_point_id = 5, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 4, .center_point_id = 6, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 5, .center_point_id = 8, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 6, .center_point_id = 9, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 7, .center_point_id = 11, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 8, .center_point_id = 12, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 9, .center_point_id = 14, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 10, .center_point_id = 15, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 11, .center_point_id = 17, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 12, .center_point_id = 18, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 13, .center_point_id = 20, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 14, .center_point_id = 21, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 15, .center_point_id = 23, .start_point_id = 22, .end_point_id = 25, .radius = 1, .is_construction = 0 },
        .{ .id = 16, .center_point_id = 24, .start_point_id = 22, .end_point_id = 25, .radius = 1, .is_construction = 0 },
        .{ .id = 17, .center_point_id = 26, .start_point_id = 25, .end_point_id = 28, .radius = 1, .is_construction = 0 },
        .{ .id = 18, .center_point_id = 27, .start_point_id = 25, .end_point_id = 28, .radius = 1, .is_construction = 0 },
        .{ .id = 19, .center_point_id = 29, .start_point_id = 28, .end_point_id = 31, .radius = 1, .is_construction = 0 },
        .{ .id = 20, .center_point_id = 30, .start_point_id = 28, .end_point_id = 31, .radius = 1, .is_construction = 0 },
    };
    var tenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var tenchain_count: u32 = 0;
    const tenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &tenchain_arcs,
        20,
        &tenchain_regions,
        &tenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, tenchain_st);
    try testing.expectEqual(@as(u32, 10), tenchain_count);
    try testing.expect(tenchain_regions != null);
    if (tenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var tenchain_slot: u32 = 0;
        while (tenchain_slot < 10) : (tenchain_slot += 1) {
            try testing.expect(@abs(r[tenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(tenchain_regions);
    }

    var elevenchain_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 3.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 1, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 0.5, .y = 5.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 0.5, .y = 7.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 0, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 1, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 0.5, .y = 9.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 0, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 1, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0.5, .y = 11.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 1, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 0.5, .y = 13.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 23, .x = 0, .y = 7.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 24, .x = 1, .y = 7.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 25, .x = 0.5, .y = 15.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 26, .x = 0, .y = 8.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 27, .x = 1, .y = 8.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 28, .x = 0.5, .y = 17.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 29, .x = 0, .y = 9.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 30, .x = 1, .y = 9.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 31, .x = 0.5, .y = 19.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 32, .x = 0, .y = 10.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 33, .x = 1, .y = 10.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 34, .x = 0.5, .y = 21.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&elevenchain_pts);
    var elevenchain_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{ .id = 1, .center_point_id = 1, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 2, .center_point_id = 2, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 3, .center_point_id = 5, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 4, .center_point_id = 6, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 5, .center_point_id = 8, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 6, .center_point_id = 9, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 7, .center_point_id = 11, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 8, .center_point_id = 12, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 9, .center_point_id = 14, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 10, .center_point_id = 15, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 11, .center_point_id = 17, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 12, .center_point_id = 18, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 13, .center_point_id = 20, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 14, .center_point_id = 21, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 15, .center_point_id = 23, .start_point_id = 22, .end_point_id = 25, .radius = 1, .is_construction = 0 },
        .{ .id = 16, .center_point_id = 24, .start_point_id = 22, .end_point_id = 25, .radius = 1, .is_construction = 0 },
        .{ .id = 17, .center_point_id = 26, .start_point_id = 25, .end_point_id = 28, .radius = 1, .is_construction = 0 },
        .{ .id = 18, .center_point_id = 27, .start_point_id = 25, .end_point_id = 28, .radius = 1, .is_construction = 0 },
        .{ .id = 19, .center_point_id = 29, .start_point_id = 28, .end_point_id = 31, .radius = 1, .is_construction = 0 },
        .{ .id = 20, .center_point_id = 30, .start_point_id = 28, .end_point_id = 31, .radius = 1, .is_construction = 0 },
        .{ .id = 21, .center_point_id = 32, .start_point_id = 31, .end_point_id = 34, .radius = 1, .is_construction = 0 },
        .{ .id = 22, .center_point_id = 33, .start_point_id = 31, .end_point_id = 34, .radius = 1, .is_construction = 0 },
    };
    var elevenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var elevenchain_count: u32 = 0;
    const elevenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &elevenchain_arcs,
        22,
        &elevenchain_regions,
        &elevenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, elevenchain_st);
    try testing.expectEqual(@as(u32, 11), elevenchain_count);
    try testing.expect(elevenchain_regions != null);
    if (elevenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var elevenchain_slot: u32 = 0;
        while (elevenchain_slot < 11) : (elevenchain_slot += 1) {
            try testing.expect(@abs(r[elevenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(elevenchain_regions);
    }

    var twelvechain_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 3.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 1, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 0.5, .y = 5.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 0.5, .y = 7.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 0, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 1, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 0.5, .y = 9.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 0, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 1, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0.5, .y = 11.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 1, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 0.5, .y = 13.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 23, .x = 0, .y = 7.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 24, .x = 1, .y = 7.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 25, .x = 0.5, .y = 15.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 26, .x = 0, .y = 8.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 27, .x = 1, .y = 8.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 28, .x = 0.5, .y = 17.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 29, .x = 0, .y = 9.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 30, .x = 1, .y = 9.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 31, .x = 0.5, .y = 19.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 32, .x = 0, .y = 10.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 33, .x = 1, .y = 10.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 34, .x = 0.5, .y = 21.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 35, .x = 0, .y = 11.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 36, .x = 1, .y = 11.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 37, .x = 0.5, .y = 23.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&twelvechain_pts);
    var twelvechain_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{ .id = 1, .center_point_id = 1, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 2, .center_point_id = 2, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 3, .center_point_id = 5, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 4, .center_point_id = 6, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 5, .center_point_id = 8, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 6, .center_point_id = 9, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 7, .center_point_id = 11, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 8, .center_point_id = 12, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 9, .center_point_id = 14, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 10, .center_point_id = 15, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 11, .center_point_id = 17, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 12, .center_point_id = 18, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 13, .center_point_id = 20, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 14, .center_point_id = 21, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 15, .center_point_id = 23, .start_point_id = 22, .end_point_id = 25, .radius = 1, .is_construction = 0 },
        .{ .id = 16, .center_point_id = 24, .start_point_id = 22, .end_point_id = 25, .radius = 1, .is_construction = 0 },
        .{ .id = 17, .center_point_id = 26, .start_point_id = 25, .end_point_id = 28, .radius = 1, .is_construction = 0 },
        .{ .id = 18, .center_point_id = 27, .start_point_id = 25, .end_point_id = 28, .radius = 1, .is_construction = 0 },
        .{ .id = 19, .center_point_id = 29, .start_point_id = 28, .end_point_id = 31, .radius = 1, .is_construction = 0 },
        .{ .id = 20, .center_point_id = 30, .start_point_id = 28, .end_point_id = 31, .radius = 1, .is_construction = 0 },
        .{ .id = 21, .center_point_id = 32, .start_point_id = 31, .end_point_id = 34, .radius = 1, .is_construction = 0 },
        .{ .id = 22, .center_point_id = 33, .start_point_id = 31, .end_point_id = 34, .radius = 1, .is_construction = 0 },
        .{ .id = 23, .center_point_id = 35, .start_point_id = 34, .end_point_id = 37, .radius = 1, .is_construction = 0 },
        .{ .id = 24, .center_point_id = 36, .start_point_id = 34, .end_point_id = 37, .radius = 1, .is_construction = 0 },
    };
    var twelvechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twelvechain_count: u32 = 0;
    const twelvechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twelvechain_arcs,
        24,
        &twelvechain_regions,
        &twelvechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twelvechain_st);
    try testing.expectEqual(@as(u32, 12), twelvechain_count);
    try testing.expect(twelvechain_regions != null);
    if (twelvechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var twelvechain_slot: u32 = 0;
        while (twelvechain_slot < 12) : (twelvechain_slot += 1) {
            try testing.expect(@abs(r[twelvechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(twelvechain_regions);
    }

    var thirteenchain_pts = [_]cad.c_abi.CadSketchPoint2D{
        .{ .id = 1, .x = 0, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 2, .x = 1, .y = 0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 3, .x = 0.5, .y = @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 4, .x = 0.5, .y = -@sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 5, .x = 0, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 6, .x = 1, .y = @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 7, .x = 0.5, .y = 3.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 8, .x = 0, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 9, .x = 1, .y = 2.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 10, .x = 0.5, .y = 5.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 11, .x = 0, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 12, .x = 1, .y = 3.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 13, .x = 0.5, .y = 7.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 14, .x = 0, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 15, .x = 1, .y = 4.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 16, .x = 0.5, .y = 9.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 17, .x = 0, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 18, .x = 1, .y = 5.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 19, .x = 0.5, .y = 11.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 20, .x = 0, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 21, .x = 1, .y = 6.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 22, .x = 0.5, .y = 13.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 23, .x = 0, .y = 7.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 24, .x = 1, .y = 7.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 25, .x = 0.5, .y = 15.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 26, .x = 0, .y = 8.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 27, .x = 1, .y = 8.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 28, .x = 0.5, .y = 17.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 29, .x = 0, .y = 9.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 30, .x = 1, .y = 9.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 31, .x = 0.5, .y = 19.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 32, .x = 0, .y = 10.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 33, .x = 1, .y = 10.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 34, .x = 0.5, .y = 21.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 35, .x = 0, .y = 11.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 36, .x = 1, .y = 11.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 37, .x = 0.5, .y = 23.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
        .{ .id = 38, .x = 0, .y = 12.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 39, .x = 1, .y = 12.0 * @sqrt(3.0), .is_fixed = 0, .is_construction = 0 },
        .{ .id = 40, .x = 0.5, .y = 25.0 * @sqrt(3.0) / 2.0, .is_fixed = 0, .is_construction = 0 },
    };
    cad.sketch2d.bindRegionPoints(&thirteenchain_pts);
    var thirteenchain_arcs = [_]cad.c_abi.CadSketchArc2D{
        .{ .id = 1, .center_point_id = 1, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 2, .center_point_id = 2, .start_point_id = 3, .end_point_id = 4, .radius = 1, .is_construction = 0 },
        .{ .id = 3, .center_point_id = 5, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 4, .center_point_id = 6, .start_point_id = 3, .end_point_id = 7, .radius = 1, .is_construction = 0 },
        .{ .id = 5, .center_point_id = 8, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 6, .center_point_id = 9, .start_point_id = 7, .end_point_id = 10, .radius = 1, .is_construction = 0 },
        .{ .id = 7, .center_point_id = 11, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 8, .center_point_id = 12, .start_point_id = 10, .end_point_id = 13, .radius = 1, .is_construction = 0 },
        .{ .id = 9, .center_point_id = 14, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 10, .center_point_id = 15, .start_point_id = 13, .end_point_id = 16, .radius = 1, .is_construction = 0 },
        .{ .id = 11, .center_point_id = 17, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 12, .center_point_id = 18, .start_point_id = 16, .end_point_id = 19, .radius = 1, .is_construction = 0 },
        .{ .id = 13, .center_point_id = 20, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 14, .center_point_id = 21, .start_point_id = 19, .end_point_id = 22, .radius = 1, .is_construction = 0 },
        .{ .id = 15, .center_point_id = 23, .start_point_id = 22, .end_point_id = 25, .radius = 1, .is_construction = 0 },
        .{ .id = 16, .center_point_id = 24, .start_point_id = 22, .end_point_id = 25, .radius = 1, .is_construction = 0 },
        .{ .id = 17, .center_point_id = 26, .start_point_id = 25, .end_point_id = 28, .radius = 1, .is_construction = 0 },
        .{ .id = 18, .center_point_id = 27, .start_point_id = 25, .end_point_id = 28, .radius = 1, .is_construction = 0 },
        .{ .id = 19, .center_point_id = 29, .start_point_id = 28, .end_point_id = 31, .radius = 1, .is_construction = 0 },
        .{ .id = 20, .center_point_id = 30, .start_point_id = 28, .end_point_id = 31, .radius = 1, .is_construction = 0 },
        .{ .id = 21, .center_point_id = 32, .start_point_id = 31, .end_point_id = 34, .radius = 1, .is_construction = 0 },
        .{ .id = 22, .center_point_id = 33, .start_point_id = 31, .end_point_id = 34, .radius = 1, .is_construction = 0 },
        .{ .id = 23, .center_point_id = 35, .start_point_id = 34, .end_point_id = 37, .radius = 1, .is_construction = 0 },
        .{ .id = 24, .center_point_id = 36, .start_point_id = 34, .end_point_id = 37, .radius = 1, .is_construction = 0 },
        .{ .id = 25, .center_point_id = 38, .start_point_id = 37, .end_point_id = 40, .radius = 1, .is_construction = 0 },
        .{ .id = 26, .center_point_id = 39, .start_point_id = 37, .end_point_id = 40, .radius = 1, .is_construction = 0 },
    };
    var thirteenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var thirteenchain_count: u32 = 0;
    const thirteenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &thirteenchain_arcs,
        26,
        &thirteenchain_regions,
        &thirteenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, thirteenchain_st);
    try testing.expectEqual(@as(u32, 13), thirteenchain_count);
    try testing.expect(thirteenchain_regions != null);
    if (thirteenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var thirteenchain_slot: u32 = 0;
        while (thirteenchain_slot < 13) : (thirteenchain_slot += 1) {
            try testing.expect(@abs(r[thirteenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(thirteenchain_regions);
    }

    var fourteenchain_pts: [43]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fourteenchain_pts.len) : (slot += 1) {
            fourteenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fourteenchain_s3 = @sqrt(3.0);
    fourteenchain_pts[0].y = 0;
    fourteenchain_pts[1].x = 1;
    fourteenchain_pts[2].x = 0.5;
    fourteenchain_pts[2].y = fourteenchain_s3 / 2.0;
    fourteenchain_pts[3].x = 0.5;
    fourteenchain_pts[3].y = -fourteenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 14) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fourteenchain_s3;
            fourteenchain_pts[1 + 3 * slot].y = y;
            fourteenchain_pts[2 + 3 * slot].x = 1;
            fourteenchain_pts[2 + 3 * slot].y = y;
            fourteenchain_pts[3 + 3 * slot].x = 0.5;
            fourteenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fourteenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fourteenchain_pts);
    var fourteenchain_arcs: [28]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 14) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fourteenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fourteenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fourteenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fourteenchain_count: u32 = 0;
    const fourteenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fourteenchain_arcs,
        28,
        &fourteenchain_regions,
        &fourteenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fourteenchain_st);
    try testing.expectEqual(@as(u32, 14), fourteenchain_count);
    try testing.expect(fourteenchain_regions != null);
    if (fourteenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fourteenchain_slot: u32 = 0;
        while (fourteenchain_slot < 14) : (fourteenchain_slot += 1) {
            try testing.expect(@abs(r[fourteenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fourteenchain_regions);
    }

    var fifteenchain_pts: [46]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fifteenchain_pts.len) : (slot += 1) {
            fifteenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fifteenchain_s3 = @sqrt(3.0);
    fifteenchain_pts[1].x = 1;
    fifteenchain_pts[2].x = 0.5;
    fifteenchain_pts[2].y = fifteenchain_s3 / 2.0;
    fifteenchain_pts[3].x = 0.5;
    fifteenchain_pts[3].y = -fifteenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 15) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fifteenchain_s3;
            fifteenchain_pts[1 + 3 * slot].y = y;
            fifteenchain_pts[2 + 3 * slot].x = 1;
            fifteenchain_pts[2 + 3 * slot].y = y;
            fifteenchain_pts[3 + 3 * slot].x = 0.5;
            fifteenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fifteenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fifteenchain_pts);
    var fifteenchain_arcs: [30]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 15) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fifteenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fifteenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fifteenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fifteenchain_count: u32 = 0;
    const fifteenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fifteenchain_arcs,
        30,
        &fifteenchain_regions,
        &fifteenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fifteenchain_st);
    try testing.expectEqual(@as(u32, 15), fifteenchain_count);
    try testing.expect(fifteenchain_regions != null);
    if (fifteenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fifteenchain_slot: u32 = 0;
        while (fifteenchain_slot < 15) : (fifteenchain_slot += 1) {
            try testing.expect(@abs(r[fifteenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fifteenchain_regions);
    }

    var sixteenchain_pts: [49]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < sixteenchain_pts.len) : (slot += 1) {
            sixteenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const sixteenchain_s3 = @sqrt(3.0);
    sixteenchain_pts[1].x = 1;
    sixteenchain_pts[2].x = 0.5;
    sixteenchain_pts[2].y = sixteenchain_s3 / 2.0;
    sixteenchain_pts[3].x = 0.5;
    sixteenchain_pts[3].y = -sixteenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 16) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * sixteenchain_s3;
            sixteenchain_pts[1 + 3 * slot].y = y;
            sixteenchain_pts[2 + 3 * slot].x = 1;
            sixteenchain_pts[2 + 3 * slot].y = y;
            sixteenchain_pts[3 + 3 * slot].x = 0.5;
            sixteenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * sixteenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&sixteenchain_pts);
    var sixteenchain_arcs: [32]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 16) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            sixteenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            sixteenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var sixteenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixteenchain_count: u32 = 0;
    const sixteenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sixteenchain_arcs,
        32,
        &sixteenchain_regions,
        &sixteenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixteenchain_st);
    try testing.expectEqual(@as(u32, 16), sixteenchain_count);
    try testing.expect(sixteenchain_regions != null);
    if (sixteenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sixteenchain_slot: u32 = 0;
        while (sixteenchain_slot < 16) : (sixteenchain_slot += 1) {
            try testing.expect(@abs(r[sixteenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sixteenchain_regions);
    }

    var seventeenchain_pts: [52]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < seventeenchain_pts.len) : (slot += 1) {
            seventeenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const seventeenchain_s3 = @sqrt(3.0);
    seventeenchain_pts[1].x = 1;
    seventeenchain_pts[2].x = 0.5;
    seventeenchain_pts[2].y = seventeenchain_s3 / 2.0;
    seventeenchain_pts[3].x = 0.5;
    seventeenchain_pts[3].y = -seventeenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 17) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * seventeenchain_s3;
            seventeenchain_pts[1 + 3 * slot].y = y;
            seventeenchain_pts[2 + 3 * slot].x = 1;
            seventeenchain_pts[2 + 3 * slot].y = y;
            seventeenchain_pts[3 + 3 * slot].x = 0.5;
            seventeenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * seventeenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&seventeenchain_pts);
    var seventeenchain_arcs: [34]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 17) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            seventeenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            seventeenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var seventeenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var seventeenchain_count: u32 = 0;
    const seventeenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &seventeenchain_arcs,
        34,
        &seventeenchain_regions,
        &seventeenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, seventeenchain_st);
    try testing.expectEqual(@as(u32, 17), seventeenchain_count);
    try testing.expect(seventeenchain_regions != null);
    if (seventeenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var seventeenchain_slot: u32 = 0;
        while (seventeenchain_slot < 17) : (seventeenchain_slot += 1) {
            try testing.expect(@abs(r[seventeenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(seventeenchain_regions);
    }

    var eighteenchain_pts: [55]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < eighteenchain_pts.len) : (slot += 1) {
            eighteenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const eighteenchain_s3 = @sqrt(3.0);
    eighteenchain_pts[1].x = 1;
    eighteenchain_pts[2].x = 0.5;
    eighteenchain_pts[2].y = eighteenchain_s3 / 2.0;
    eighteenchain_pts[3].x = 0.5;
    eighteenchain_pts[3].y = -eighteenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 18) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * eighteenchain_s3;
            eighteenchain_pts[1 + 3 * slot].y = y;
            eighteenchain_pts[2 + 3 * slot].x = 1;
            eighteenchain_pts[2 + 3 * slot].y = y;
            eighteenchain_pts[3 + 3 * slot].x = 0.5;
            eighteenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * eighteenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&eighteenchain_pts);
    var eighteenchain_arcs: [36]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 18) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            eighteenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            eighteenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var eighteenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eighteenchain_count: u32 = 0;
    const eighteenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &eighteenchain_arcs,
        36,
        &eighteenchain_regions,
        &eighteenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eighteenchain_st);
    try testing.expectEqual(@as(u32, 18), eighteenchain_count);
    try testing.expect(eighteenchain_regions != null);
    if (eighteenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eighteenchain_slot: u32 = 0;
        while (eighteenchain_slot < 18) : (eighteenchain_slot += 1) {
            try testing.expect(@abs(r[eighteenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(eighteenchain_regions);
    }

    var nineteenchain_pts: [58]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < nineteenchain_pts.len) : (slot += 1) {
            nineteenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const nineteenchain_s3 = @sqrt(3.0);
    nineteenchain_pts[1].x = 1;
    nineteenchain_pts[2].x = 0.5;
    nineteenchain_pts[2].y = nineteenchain_s3 / 2.0;
    nineteenchain_pts[3].x = 0.5;
    nineteenchain_pts[3].y = -nineteenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 19) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * nineteenchain_s3;
            nineteenchain_pts[1 + 3 * slot].y = y;
            nineteenchain_pts[2 + 3 * slot].x = 1;
            nineteenchain_pts[2 + 3 * slot].y = y;
            nineteenchain_pts[3 + 3 * slot].x = 0.5;
            nineteenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * nineteenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&nineteenchain_pts);
    var nineteenchain_arcs: [38]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 19) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            nineteenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            nineteenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var nineteenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var nineteenchain_count: u32 = 0;
    const nineteenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &nineteenchain_arcs,
        38,
        &nineteenchain_regions,
        &nineteenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, nineteenchain_st);
    try testing.expectEqual(@as(u32, 19), nineteenchain_count);
    try testing.expect(nineteenchain_regions != null);
    if (nineteenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var nineteenchain_slot: u32 = 0;
        while (nineteenchain_slot < 19) : (nineteenchain_slot += 1) {
            try testing.expect(@abs(r[nineteenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(nineteenchain_regions);
    }

    var twentychain_pts: [61]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < twentychain_pts.len) : (slot += 1) {
            twentychain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const twentychain_s3 = @sqrt(3.0);
    twentychain_pts[1].x = 1;
    twentychain_pts[2].x = 0.5;
    twentychain_pts[2].y = twentychain_s3 / 2.0;
    twentychain_pts[3].x = 0.5;
    twentychain_pts[3].y = -twentychain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 20) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * twentychain_s3;
            twentychain_pts[1 + 3 * slot].y = y;
            twentychain_pts[2 + 3 * slot].x = 1;
            twentychain_pts[2 + 3 * slot].y = y;
            twentychain_pts[3 + 3 * slot].x = 0.5;
            twentychain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * twentychain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&twentychain_pts);
    var twentychain_arcs: [40]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 20) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            twentychain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            twentychain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var twentychain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twentychain_count: u32 = 0;
    const twentychain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twentychain_arcs,
        40,
        &twentychain_regions,
        &twentychain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twentychain_st);
    try testing.expectEqual(@as(u32, 20), twentychain_count);
    try testing.expect(twentychain_regions != null);
    if (twentychain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var twentychain_slot: u32 = 0;
        while (twentychain_slot < 20) : (twentychain_slot += 1) {
            try testing.expect(@abs(r[twentychain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(twentychain_regions);
    }

    var twentyonechain_pts: [64]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < twentyonechain_pts.len) : (slot += 1) {
            twentyonechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const twentyonechain_s3 = @sqrt(3.0);
    twentyonechain_pts[1].x = 1;
    twentyonechain_pts[2].x = 0.5;
    twentyonechain_pts[2].y = twentyonechain_s3 / 2.0;
    twentyonechain_pts[3].x = 0.5;
    twentyonechain_pts[3].y = -twentyonechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 21) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * twentyonechain_s3;
            twentyonechain_pts[1 + 3 * slot].y = y;
            twentyonechain_pts[2 + 3 * slot].x = 1;
            twentyonechain_pts[2 + 3 * slot].y = y;
            twentyonechain_pts[3 + 3 * slot].x = 0.5;
            twentyonechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * twentyonechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&twentyonechain_pts);
    var twentyonechain_arcs: [42]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 21) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            twentyonechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            twentyonechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var twentyonechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twentyonechain_count: u32 = 0;
    const twentyonechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twentyonechain_arcs,
        42,
        &twentyonechain_regions,
        &twentyonechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twentyonechain_st);
    try testing.expectEqual(@as(u32, 21), twentyonechain_count);
    try testing.expect(twentyonechain_regions != null);
    if (twentyonechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var twentyonechain_slot: u32 = 0;
        while (twentyonechain_slot < 21) : (twentyonechain_slot += 1) {
            try testing.expect(@abs(r[twentyonechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(twentyonechain_regions);
    }

    var twentytwochain_pts: [67]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < twentytwochain_pts.len) : (slot += 1) {
            twentytwochain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const twentytwochain_s3 = @sqrt(3.0);
    twentytwochain_pts[1].x = 1;
    twentytwochain_pts[2].x = 0.5;
    twentytwochain_pts[2].y = twentytwochain_s3 / 2.0;
    twentytwochain_pts[3].x = 0.5;
    twentytwochain_pts[3].y = -twentytwochain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 22) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * twentytwochain_s3;
            twentytwochain_pts[1 + 3 * slot].y = y;
            twentytwochain_pts[2 + 3 * slot].x = 1;
            twentytwochain_pts[2 + 3 * slot].y = y;
            twentytwochain_pts[3 + 3 * slot].x = 0.5;
            twentytwochain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * twentytwochain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&twentytwochain_pts);
    var twentytwochain_arcs: [44]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 22) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            twentytwochain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            twentytwochain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var twentytwochain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twentytwochain_count: u32 = 0;
    const twentytwochain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twentytwochain_arcs,
        44,
        &twentytwochain_regions,
        &twentytwochain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twentytwochain_st);
    try testing.expectEqual(@as(u32, 22), twentytwochain_count);
    try testing.expect(twentytwochain_regions != null);
    if (twentytwochain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var twentytwochain_slot: u32 = 0;
        while (twentytwochain_slot < 22) : (twentytwochain_slot += 1) {
            try testing.expect(@abs(r[twentytwochain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(twentytwochain_regions);
    }

    var twentythreechain_pts: [70]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < twentythreechain_pts.len) : (slot += 1) {
            twentythreechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const twentythreechain_s3 = @sqrt(3.0);
    twentythreechain_pts[1].x = 1;
    twentythreechain_pts[2].x = 0.5;
    twentythreechain_pts[2].y = twentythreechain_s3 / 2.0;
    twentythreechain_pts[3].x = 0.5;
    twentythreechain_pts[3].y = -twentythreechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 23) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * twentythreechain_s3;
            twentythreechain_pts[1 + 3 * slot].y = y;
            twentythreechain_pts[2 + 3 * slot].x = 1;
            twentythreechain_pts[2 + 3 * slot].y = y;
            twentythreechain_pts[3 + 3 * slot].x = 0.5;
            twentythreechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * twentythreechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&twentythreechain_pts);
    var twentythreechain_arcs: [46]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 23) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            twentythreechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            twentythreechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var twentythreechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twentythreechain_count: u32 = 0;
    const twentythreechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twentythreechain_arcs,
        46,
        &twentythreechain_regions,
        &twentythreechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twentythreechain_st);
    try testing.expectEqual(@as(u32, 23), twentythreechain_count);
    try testing.expect(twentythreechain_regions != null);
    if (twentythreechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var twentythreechain_slot: u32 = 0;
        while (twentythreechain_slot < 23) : (twentythreechain_slot += 1) {
            try testing.expect(@abs(r[twentythreechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(twentythreechain_regions);
    }

    var twentyfourchain_pts: [73]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < twentyfourchain_pts.len) : (slot += 1) {
            twentyfourchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const twentyfourchain_s3 = @sqrt(3.0);
    twentyfourchain_pts[1].x = 1;
    twentyfourchain_pts[2].x = 0.5;
    twentyfourchain_pts[2].y = twentyfourchain_s3 / 2.0;
    twentyfourchain_pts[3].x = 0.5;
    twentyfourchain_pts[3].y = -twentyfourchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 24) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * twentyfourchain_s3;
            twentyfourchain_pts[1 + 3 * slot].y = y;
            twentyfourchain_pts[2 + 3 * slot].x = 1;
            twentyfourchain_pts[2 + 3 * slot].y = y;
            twentyfourchain_pts[3 + 3 * slot].x = 0.5;
            twentyfourchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * twentyfourchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&twentyfourchain_pts);
    var twentyfourchain_arcs: [48]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 24) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            twentyfourchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            twentyfourchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var twentyfourchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twentyfourchain_count: u32 = 0;
    const twentyfourchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twentyfourchain_arcs,
        48,
        &twentyfourchain_regions,
        &twentyfourchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twentyfourchain_st);
    try testing.expectEqual(@as(u32, 24), twentyfourchain_count);
    try testing.expect(twentyfourchain_regions != null);
    if (twentyfourchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var twentyfourchain_slot: u32 = 0;
        while (twentyfourchain_slot < 24) : (twentyfourchain_slot += 1) {
            try testing.expect(@abs(r[twentyfourchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(twentyfourchain_regions);
    }

    var twentyfivechain_pts: [76]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < twentyfivechain_pts.len) : (slot += 1) {
            twentyfivechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const twentyfivechain_s3 = @sqrt(3.0);
    twentyfivechain_pts[1].x = 1;
    twentyfivechain_pts[2].x = 0.5;
    twentyfivechain_pts[2].y = twentyfivechain_s3 / 2.0;
    twentyfivechain_pts[3].x = 0.5;
    twentyfivechain_pts[3].y = -twentyfivechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 25) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * twentyfivechain_s3;
            twentyfivechain_pts[1 + 3 * slot].y = y;
            twentyfivechain_pts[2 + 3 * slot].x = 1;
            twentyfivechain_pts[2 + 3 * slot].y = y;
            twentyfivechain_pts[3 + 3 * slot].x = 0.5;
            twentyfivechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * twentyfivechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&twentyfivechain_pts);
    var twentyfivechain_arcs: [50]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 25) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            twentyfivechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            twentyfivechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var twentyfivechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twentyfivechain_count: u32 = 0;
    const twentyfivechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twentyfivechain_arcs,
        50,
        &twentyfivechain_regions,
        &twentyfivechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twentyfivechain_st);
    try testing.expectEqual(@as(u32, 25), twentyfivechain_count);
    try testing.expect(twentyfivechain_regions != null);
    if (twentyfivechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var twentyfivechain_slot: u32 = 0;
        while (twentyfivechain_slot < 25) : (twentyfivechain_slot += 1) {
            try testing.expect(@abs(r[twentyfivechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(twentyfivechain_regions);
    }

    var twentysixchain_pts: [79]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < twentysixchain_pts.len) : (slot += 1) {
            twentysixchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const twentysixchain_s3 = @sqrt(3.0);
    twentysixchain_pts[1].x = 1;
    twentysixchain_pts[2].x = 0.5;
    twentysixchain_pts[2].y = twentysixchain_s3 / 2.0;
    twentysixchain_pts[3].x = 0.5;
    twentysixchain_pts[3].y = -twentysixchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 26) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * twentysixchain_s3;
            twentysixchain_pts[1 + 3 * slot].y = y;
            twentysixchain_pts[2 + 3 * slot].x = 1;
            twentysixchain_pts[2 + 3 * slot].y = y;
            twentysixchain_pts[3 + 3 * slot].x = 0.5;
            twentysixchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * twentysixchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&twentysixchain_pts);
    var twentysixchain_arcs: [52]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 26) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            twentysixchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            twentysixchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var twentysixchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twentysixchain_count: u32 = 0;
    const twentysixchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twentysixchain_arcs,
        52,
        &twentysixchain_regions,
        &twentysixchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twentysixchain_st);
    try testing.expectEqual(@as(u32, 26), twentysixchain_count);
    try testing.expect(twentysixchain_regions != null);
    if (twentysixchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var twentysixchain_slot: u32 = 0;
        while (twentysixchain_slot < 26) : (twentysixchain_slot += 1) {
            try testing.expect(@abs(r[twentysixchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(twentysixchain_regions);
    }

    var twentysevenchain_pts: [82]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < twentysevenchain_pts.len) : (slot += 1) {
            twentysevenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const twentysevenchain_s3 = @sqrt(3.0);
    twentysevenchain_pts[1].x = 1;
    twentysevenchain_pts[2].x = 0.5;
    twentysevenchain_pts[2].y = twentysevenchain_s3 / 2.0;
    twentysevenchain_pts[3].x = 0.5;
    twentysevenchain_pts[3].y = -twentysevenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 27) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * twentysevenchain_s3;
            twentysevenchain_pts[1 + 3 * slot].y = y;
            twentysevenchain_pts[2 + 3 * slot].x = 1;
            twentysevenchain_pts[2 + 3 * slot].y = y;
            twentysevenchain_pts[3 + 3 * slot].x = 0.5;
            twentysevenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * twentysevenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&twentysevenchain_pts);
    var twentysevenchain_arcs: [54]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 27) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            twentysevenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            twentysevenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var twentysevenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twentysevenchain_count: u32 = 0;
    const twentysevenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twentysevenchain_arcs,
        54,
        &twentysevenchain_regions,
        &twentysevenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twentysevenchain_st);
    try testing.expectEqual(@as(u32, 27), twentysevenchain_count);
    try testing.expect(twentysevenchain_regions != null);
    if (twentysevenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var twentysevenchain_slot: u32 = 0;
        while (twentysevenchain_slot < 27) : (twentysevenchain_slot += 1) {
            try testing.expect(@abs(r[twentysevenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(twentysevenchain_regions);
    }

    var twentyeightchain_pts: [85]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < twentyeightchain_pts.len) : (slot += 1) {
            twentyeightchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const twentyeightchain_s3 = @sqrt(3.0);
    twentyeightchain_pts[1].x = 1;
    twentyeightchain_pts[2].x = 0.5;
    twentyeightchain_pts[2].y = twentyeightchain_s3 / 2.0;
    twentyeightchain_pts[3].x = 0.5;
    twentyeightchain_pts[3].y = -twentyeightchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 28) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * twentyeightchain_s3;
            twentyeightchain_pts[1 + 3 * slot].y = y;
            twentyeightchain_pts[2 + 3 * slot].x = 1;
            twentyeightchain_pts[2 + 3 * slot].y = y;
            twentyeightchain_pts[3 + 3 * slot].x = 0.5;
            twentyeightchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * twentyeightchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&twentyeightchain_pts);
    var twentyeightchain_arcs: [56]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 28) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            twentyeightchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            twentyeightchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var twentyeightchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twentyeightchain_count: u32 = 0;
    const twentyeightchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twentyeightchain_arcs,
        56,
        &twentyeightchain_regions,
        &twentyeightchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twentyeightchain_st);
    try testing.expectEqual(@as(u32, 28), twentyeightchain_count);
    try testing.expect(twentyeightchain_regions != null);
    if (twentyeightchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var twentyeightchain_slot: u32 = 0;
        while (twentyeightchain_slot < 28) : (twentyeightchain_slot += 1) {
            try testing.expect(@abs(r[twentyeightchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(twentyeightchain_regions);
    }

    var twentyninechain_pts: [88]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < twentyninechain_pts.len) : (slot += 1) {
            twentyninechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const twentyninechain_s3 = @sqrt(3.0);
    twentyninechain_pts[1].x = 1;
    twentyninechain_pts[2].x = 0.5;
    twentyninechain_pts[2].y = twentyninechain_s3 / 2.0;
    twentyninechain_pts[3].x = 0.5;
    twentyninechain_pts[3].y = -twentyninechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 29) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * twentyninechain_s3;
            twentyninechain_pts[1 + 3 * slot].y = y;
            twentyninechain_pts[2 + 3 * slot].x = 1;
            twentyninechain_pts[2 + 3 * slot].y = y;
            twentyninechain_pts[3 + 3 * slot].x = 0.5;
            twentyninechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * twentyninechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&twentyninechain_pts);
    var twentyninechain_arcs: [58]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 29) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            twentyninechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            twentyninechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var twentyninechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var twentyninechain_count: u32 = 0;
    const twentyninechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &twentyninechain_arcs,
        58,
        &twentyninechain_regions,
        &twentyninechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, twentyninechain_st);
    try testing.expectEqual(@as(u32, 29), twentyninechain_count);
    try testing.expect(twentyninechain_regions != null);
    if (twentyninechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var twentyninechain_slot: u32 = 0;
        while (twentyninechain_slot < 29) : (twentyninechain_slot += 1) {
            try testing.expect(@abs(r[twentyninechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(twentyninechain_regions);
    }

    var thirtychain_pts: [91]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < thirtychain_pts.len) : (slot += 1) {
            thirtychain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const thirtychain_s3 = @sqrt(3.0);
    thirtychain_pts[1].x = 1;
    thirtychain_pts[2].x = 0.5;
    thirtychain_pts[2].y = thirtychain_s3 / 2.0;
    thirtychain_pts[3].x = 0.5;
    thirtychain_pts[3].y = -thirtychain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 30) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * thirtychain_s3;
            thirtychain_pts[1 + 3 * slot].y = y;
            thirtychain_pts[2 + 3 * slot].x = 1;
            thirtychain_pts[2 + 3 * slot].y = y;
            thirtychain_pts[3 + 3 * slot].x = 0.5;
            thirtychain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * thirtychain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&thirtychain_pts);
    var thirtychain_arcs: [60]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 30) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            thirtychain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            thirtychain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var thirtychain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var thirtychain_count: u32 = 0;
    const thirtychain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &thirtychain_arcs,
        60,
        &thirtychain_regions,
        &thirtychain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, thirtychain_st);
    try testing.expectEqual(@as(u32, 30), thirtychain_count);
    try testing.expect(thirtychain_regions != null);
    if (thirtychain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var thirtychain_slot: u32 = 0;
        while (thirtychain_slot < 30) : (thirtychain_slot += 1) {
            try testing.expect(@abs(r[thirtychain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(thirtychain_regions);
    }

    var thirtyonechain_pts: [94]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < thirtyonechain_pts.len) : (slot += 1) {
            thirtyonechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const thirtyonechain_s3 = @sqrt(3.0);
    thirtyonechain_pts[1].x = 1;
    thirtyonechain_pts[2].x = 0.5;
    thirtyonechain_pts[2].y = thirtyonechain_s3 / 2.0;
    thirtyonechain_pts[3].x = 0.5;
    thirtyonechain_pts[3].y = -thirtyonechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 31) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * thirtyonechain_s3;
            thirtyonechain_pts[1 + 3 * slot].y = y;
            thirtyonechain_pts[2 + 3 * slot].x = 1;
            thirtyonechain_pts[2 + 3 * slot].y = y;
            thirtyonechain_pts[3 + 3 * slot].x = 0.5;
            thirtyonechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * thirtyonechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&thirtyonechain_pts);
    var thirtyonechain_arcs: [62]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 31) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            thirtyonechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            thirtyonechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var thirtyonechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var thirtyonechain_count: u32 = 0;
    const thirtyonechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &thirtyonechain_arcs,
        62,
        &thirtyonechain_regions,
        &thirtyonechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, thirtyonechain_st);
    try testing.expectEqual(@as(u32, 31), thirtyonechain_count);
    try testing.expect(thirtyonechain_regions != null);
    if (thirtyonechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var thirtyonechain_slot: u32 = 0;
        while (thirtyonechain_slot < 31) : (thirtyonechain_slot += 1) {
            try testing.expect(@abs(r[thirtyonechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(thirtyonechain_regions);
    }

    var thirtytwochain_pts: [97]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < thirtytwochain_pts.len) : (slot += 1) {
            thirtytwochain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const thirtytwochain_s3 = @sqrt(3.0);
    thirtytwochain_pts[1].x = 1;
    thirtytwochain_pts[2].x = 0.5;
    thirtytwochain_pts[2].y = thirtytwochain_s3 / 2.0;
    thirtytwochain_pts[3].x = 0.5;
    thirtytwochain_pts[3].y = -thirtytwochain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 32) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * thirtytwochain_s3;
            thirtytwochain_pts[1 + 3 * slot].y = y;
            thirtytwochain_pts[2 + 3 * slot].x = 1;
            thirtytwochain_pts[2 + 3 * slot].y = y;
            thirtytwochain_pts[3 + 3 * slot].x = 0.5;
            thirtytwochain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * thirtytwochain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&thirtytwochain_pts);
    var thirtytwochain_arcs: [64]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 32) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            thirtytwochain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            thirtytwochain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var thirtytwochain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var thirtytwochain_count: u32 = 0;
    const thirtytwochain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &thirtytwochain_arcs,
        64,
        &thirtytwochain_regions,
        &thirtytwochain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, thirtytwochain_st);
    try testing.expectEqual(@as(u32, 32), thirtytwochain_count);
    try testing.expect(thirtytwochain_regions != null);
    if (thirtytwochain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var thirtytwochain_slot: u32 = 0;
        while (thirtytwochain_slot < 32) : (thirtytwochain_slot += 1) {
            try testing.expect(@abs(r[thirtytwochain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(thirtytwochain_regions);
    }

    var thirtythreechain_pts: [100]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < thirtythreechain_pts.len) : (slot += 1) {
            thirtythreechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const thirtythreechain_s3 = @sqrt(3.0);
    thirtythreechain_pts[1].x = 1;
    thirtythreechain_pts[2].x = 0.5;
    thirtythreechain_pts[2].y = thirtythreechain_s3 / 2.0;
    thirtythreechain_pts[3].x = 0.5;
    thirtythreechain_pts[3].y = -thirtythreechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 33) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * thirtythreechain_s3;
            thirtythreechain_pts[1 + 3 * slot].y = y;
            thirtythreechain_pts[2 + 3 * slot].x = 1;
            thirtythreechain_pts[2 + 3 * slot].y = y;
            thirtythreechain_pts[3 + 3 * slot].x = 0.5;
            thirtythreechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * thirtythreechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&thirtythreechain_pts);
    var thirtythreechain_arcs: [66]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 33) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            thirtythreechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            thirtythreechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var thirtythreechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var thirtythreechain_count: u32 = 0;
    const thirtythreechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &thirtythreechain_arcs,
        66,
        &thirtythreechain_regions,
        &thirtythreechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, thirtythreechain_st);
    try testing.expectEqual(@as(u32, 33), thirtythreechain_count);
    try testing.expect(thirtythreechain_regions != null);
    if (thirtythreechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var thirtythreechain_slot: u32 = 0;
        while (thirtythreechain_slot < 33) : (thirtythreechain_slot += 1) {
            try testing.expect(@abs(r[thirtythreechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(thirtythreechain_regions);
    }

    var thirtyfourchain_pts: [103]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < thirtyfourchain_pts.len) : (slot += 1) {
            thirtyfourchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const thirtyfourchain_s3 = @sqrt(3.0);
    thirtyfourchain_pts[1].x = 1;
    thirtyfourchain_pts[2].x = 0.5;
    thirtyfourchain_pts[2].y = thirtyfourchain_s3 / 2.0;
    thirtyfourchain_pts[3].x = 0.5;
    thirtyfourchain_pts[3].y = -thirtyfourchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 34) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * thirtyfourchain_s3;
            thirtyfourchain_pts[1 + 3 * slot].y = y;
            thirtyfourchain_pts[2 + 3 * slot].x = 1;
            thirtyfourchain_pts[2 + 3 * slot].y = y;
            thirtyfourchain_pts[3 + 3 * slot].x = 0.5;
            thirtyfourchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * thirtyfourchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&thirtyfourchain_pts);
    var thirtyfourchain_arcs: [68]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 34) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            thirtyfourchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            thirtyfourchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var thirtyfourchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var thirtyfourchain_count: u32 = 0;
    const thirtyfourchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &thirtyfourchain_arcs,
        68,
        &thirtyfourchain_regions,
        &thirtyfourchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, thirtyfourchain_st);
    try testing.expectEqual(@as(u32, 34), thirtyfourchain_count);
    try testing.expect(thirtyfourchain_regions != null);
    if (thirtyfourchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var thirtyfourchain_slot: u32 = 0;
        while (thirtyfourchain_slot < 34) : (thirtyfourchain_slot += 1) {
            try testing.expect(@abs(r[thirtyfourchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(thirtyfourchain_regions);
    }

    var thirtyfivechain_pts: [106]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < thirtyfivechain_pts.len) : (slot += 1) {
            thirtyfivechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const thirtyfivechain_s3 = @sqrt(3.0);
    thirtyfivechain_pts[1].x = 1;
    thirtyfivechain_pts[2].x = 0.5;
    thirtyfivechain_pts[2].y = thirtyfivechain_s3 / 2.0;
    thirtyfivechain_pts[3].x = 0.5;
    thirtyfivechain_pts[3].y = -thirtyfivechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 35) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * thirtyfivechain_s3;
            thirtyfivechain_pts[1 + 3 * slot].y = y;
            thirtyfivechain_pts[2 + 3 * slot].x = 1;
            thirtyfivechain_pts[2 + 3 * slot].y = y;
            thirtyfivechain_pts[3 + 3 * slot].x = 0.5;
            thirtyfivechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * thirtyfivechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&thirtyfivechain_pts);
    var thirtyfivechain_arcs: [70]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 35) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            thirtyfivechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            thirtyfivechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var thirtyfivechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var thirtyfivechain_count: u32 = 0;
    const thirtyfivechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &thirtyfivechain_arcs,
        70,
        &thirtyfivechain_regions,
        &thirtyfivechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, thirtyfivechain_st);
    try testing.expectEqual(@as(u32, 35), thirtyfivechain_count);
    try testing.expect(thirtyfivechain_regions != null);
    if (thirtyfivechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var thirtyfivechain_slot: u32 = 0;
        while (thirtyfivechain_slot < 35) : (thirtyfivechain_slot += 1) {
            try testing.expect(@abs(r[thirtyfivechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(thirtyfivechain_regions);
    }

    var thirtysixchain_pts: [109]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < thirtysixchain_pts.len) : (slot += 1) {
            thirtysixchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const thirtysixchain_s3 = @sqrt(3.0);
    thirtysixchain_pts[1].x = 1;
    thirtysixchain_pts[2].x = 0.5;
    thirtysixchain_pts[2].y = thirtysixchain_s3 / 2.0;
    thirtysixchain_pts[3].x = 0.5;
    thirtysixchain_pts[3].y = -thirtysixchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 36) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * thirtysixchain_s3;
            thirtysixchain_pts[1 + 3 * slot].y = y;
            thirtysixchain_pts[2 + 3 * slot].x = 1;
            thirtysixchain_pts[2 + 3 * slot].y = y;
            thirtysixchain_pts[3 + 3 * slot].x = 0.5;
            thirtysixchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * thirtysixchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&thirtysixchain_pts);
    var thirtysixchain_arcs: [72]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 36) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            thirtysixchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            thirtysixchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var thirtysixchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var thirtysixchain_count: u32 = 0;
    const thirtysixchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &thirtysixchain_arcs,
        72,
        &thirtysixchain_regions,
        &thirtysixchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, thirtysixchain_st);
    try testing.expectEqual(@as(u32, 36), thirtysixchain_count);
    try testing.expect(thirtysixchain_regions != null);
    if (thirtysixchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var thirtysixchain_slot: u32 = 0;
        while (thirtysixchain_slot < 36) : (thirtysixchain_slot += 1) {
            try testing.expect(@abs(r[thirtysixchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(thirtysixchain_regions);
    }

    var thirtysevenchain_pts: [112]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < thirtysevenchain_pts.len) : (slot += 1) {
            thirtysevenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const thirtysevenchain_s3 = @sqrt(3.0);
    thirtysevenchain_pts[1].x = 1;
    thirtysevenchain_pts[2].x = 0.5;
    thirtysevenchain_pts[2].y = thirtysevenchain_s3 / 2.0;
    thirtysevenchain_pts[3].x = 0.5;
    thirtysevenchain_pts[3].y = -thirtysevenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 37) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * thirtysevenchain_s3;
            thirtysevenchain_pts[1 + 3 * slot].y = y;
            thirtysevenchain_pts[2 + 3 * slot].x = 1;
            thirtysevenchain_pts[2 + 3 * slot].y = y;
            thirtysevenchain_pts[3 + 3 * slot].x = 0.5;
            thirtysevenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * thirtysevenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&thirtysevenchain_pts);
    var thirtysevenchain_arcs: [74]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 37) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            thirtysevenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            thirtysevenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var thirtysevenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var thirtysevenchain_count: u32 = 0;
    const thirtysevenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &thirtysevenchain_arcs,
        74,
        &thirtysevenchain_regions,
        &thirtysevenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, thirtysevenchain_st);
    try testing.expectEqual(@as(u32, 37), thirtysevenchain_count);
    try testing.expect(thirtysevenchain_regions != null);
    if (thirtysevenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var thirtysevenchain_slot: u32 = 0;
        while (thirtysevenchain_slot < 37) : (thirtysevenchain_slot += 1) {
            try testing.expect(@abs(r[thirtysevenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(thirtysevenchain_regions);
    }

    var thirtyeightchain_pts: [115]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < thirtyeightchain_pts.len) : (slot += 1) {
            thirtyeightchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const thirtyeightchain_s3 = @sqrt(3.0);
    thirtyeightchain_pts[1].x = 1;
    thirtyeightchain_pts[2].x = 0.5;
    thirtyeightchain_pts[2].y = thirtyeightchain_s3 / 2.0;
    thirtyeightchain_pts[3].x = 0.5;
    thirtyeightchain_pts[3].y = -thirtyeightchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 38) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * thirtyeightchain_s3;
            thirtyeightchain_pts[1 + 3 * slot].y = y;
            thirtyeightchain_pts[2 + 3 * slot].x = 1;
            thirtyeightchain_pts[2 + 3 * slot].y = y;
            thirtyeightchain_pts[3 + 3 * slot].x = 0.5;
            thirtyeightchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * thirtyeightchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&thirtyeightchain_pts);
    var thirtyeightchain_arcs: [76]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 38) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            thirtyeightchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            thirtyeightchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var thirtyeightchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var thirtyeightchain_count: u32 = 0;
    const thirtyeightchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &thirtyeightchain_arcs,
        76,
        &thirtyeightchain_regions,
        &thirtyeightchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, thirtyeightchain_st);
    try testing.expectEqual(@as(u32, 38), thirtyeightchain_count);
    try testing.expect(thirtyeightchain_regions != null);
    if (thirtyeightchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var thirtyeightchain_slot: u32 = 0;
        while (thirtyeightchain_slot < 38) : (thirtyeightchain_slot += 1) {
            try testing.expect(@abs(r[thirtyeightchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(thirtyeightchain_regions);
    }

    var thirtyninechain_pts: [118]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < thirtyninechain_pts.len) : (slot += 1) {
            thirtyninechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const thirtyninechain_s3 = @sqrt(3.0);
    thirtyninechain_pts[1].x = 1;
    thirtyninechain_pts[2].x = 0.5;
    thirtyninechain_pts[2].y = thirtyninechain_s3 / 2.0;
    thirtyninechain_pts[3].x = 0.5;
    thirtyninechain_pts[3].y = -thirtyninechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 39) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * thirtyninechain_s3;
            thirtyninechain_pts[1 + 3 * slot].y = y;
            thirtyninechain_pts[2 + 3 * slot].x = 1;
            thirtyninechain_pts[2 + 3 * slot].y = y;
            thirtyninechain_pts[3 + 3 * slot].x = 0.5;
            thirtyninechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * thirtyninechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&thirtyninechain_pts);
    var thirtyninechain_arcs: [78]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 39) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            thirtyninechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            thirtyninechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var thirtyninechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var thirtyninechain_count: u32 = 0;
    const thirtyninechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &thirtyninechain_arcs,
        78,
        &thirtyninechain_regions,
        &thirtyninechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, thirtyninechain_st);
    try testing.expectEqual(@as(u32, 39), thirtyninechain_count);
    try testing.expect(thirtyninechain_regions != null);
    if (thirtyninechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var thirtyninechain_slot: u32 = 0;
        while (thirtyninechain_slot < 39) : (thirtyninechain_slot += 1) {
            try testing.expect(@abs(r[thirtyninechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(thirtyninechain_regions);
    }

    var fortychain_pts: [121]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fortychain_pts.len) : (slot += 1) {
            fortychain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fortychain_s3 = @sqrt(3.0);
    fortychain_pts[1].x = 1;
    fortychain_pts[2].x = 0.5;
    fortychain_pts[2].y = fortychain_s3 / 2.0;
    fortychain_pts[3].x = 0.5;
    fortychain_pts[3].y = -fortychain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 40) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fortychain_s3;
            fortychain_pts[1 + 3 * slot].y = y;
            fortychain_pts[2 + 3 * slot].x = 1;
            fortychain_pts[2 + 3 * slot].y = y;
            fortychain_pts[3 + 3 * slot].x = 0.5;
            fortychain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fortychain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fortychain_pts);
    var fortychain_arcs: [80]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 40) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fortychain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fortychain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fortychain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fortychain_count: u32 = 0;
    const fortychain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fortychain_arcs,
        80,
        &fortychain_regions,
        &fortychain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fortychain_st);
    try testing.expectEqual(@as(u32, 40), fortychain_count);
    try testing.expect(fortychain_regions != null);
    if (fortychain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fortychain_slot: u32 = 0;
        while (fortychain_slot < 40) : (fortychain_slot += 1) {
            try testing.expect(@abs(r[fortychain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fortychain_regions);
    }

    var fortyonechain_pts: [124]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fortyonechain_pts.len) : (slot += 1) {
            fortyonechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fortyonechain_s3 = @sqrt(3.0);
    fortyonechain_pts[1].x = 1;
    fortyonechain_pts[2].x = 0.5;
    fortyonechain_pts[2].y = fortyonechain_s3 / 2.0;
    fortyonechain_pts[3].x = 0.5;
    fortyonechain_pts[3].y = -fortyonechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 41) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fortyonechain_s3;
            fortyonechain_pts[1 + 3 * slot].y = y;
            fortyonechain_pts[2 + 3 * slot].x = 1;
            fortyonechain_pts[2 + 3 * slot].y = y;
            fortyonechain_pts[3 + 3 * slot].x = 0.5;
            fortyonechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fortyonechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fortyonechain_pts);
    var fortyonechain_arcs: [82]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 41) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fortyonechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fortyonechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fortyonechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fortyonechain_count: u32 = 0;
    const fortyonechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fortyonechain_arcs,
        82,
        &fortyonechain_regions,
        &fortyonechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fortyonechain_st);
    try testing.expectEqual(@as(u32, 41), fortyonechain_count);
    try testing.expect(fortyonechain_regions != null);
    if (fortyonechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fortyonechain_slot: u32 = 0;
        while (fortyonechain_slot < 41) : (fortyonechain_slot += 1) {
            try testing.expect(@abs(r[fortyonechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fortyonechain_regions);
    }

    var fortytwochain_pts: [127]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fortytwochain_pts.len) : (slot += 1) {
            fortytwochain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fortytwochain_s3 = @sqrt(3.0);
    fortytwochain_pts[1].x = 1;
    fortytwochain_pts[2].x = 0.5;
    fortytwochain_pts[2].y = fortytwochain_s3 / 2.0;
    fortytwochain_pts[3].x = 0.5;
    fortytwochain_pts[3].y = -fortytwochain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 42) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fortytwochain_s3;
            fortytwochain_pts[1 + 3 * slot].y = y;
            fortytwochain_pts[2 + 3 * slot].x = 1;
            fortytwochain_pts[2 + 3 * slot].y = y;
            fortytwochain_pts[3 + 3 * slot].x = 0.5;
            fortytwochain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fortytwochain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fortytwochain_pts);
    var fortytwochain_arcs: [84]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 42) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fortytwochain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fortytwochain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fortytwochain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fortytwochain_count: u32 = 0;
    const fortytwochain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fortytwochain_arcs,
        84,
        &fortytwochain_regions,
        &fortytwochain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fortytwochain_st);
    try testing.expectEqual(@as(u32, 42), fortytwochain_count);
    try testing.expect(fortytwochain_regions != null);
    if (fortytwochain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fortytwochain_slot: u32 = 0;
        while (fortytwochain_slot < 42) : (fortytwochain_slot += 1) {
            try testing.expect(@abs(r[fortytwochain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fortytwochain_regions);
    }

    var fortythreechain_pts: [130]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fortythreechain_pts.len) : (slot += 1) {
            fortythreechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fortythreechain_s3 = @sqrt(3.0);
    fortythreechain_pts[1].x = 1;
    fortythreechain_pts[2].x = 0.5;
    fortythreechain_pts[2].y = fortythreechain_s3 / 2.0;
    fortythreechain_pts[3].x = 0.5;
    fortythreechain_pts[3].y = -fortythreechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 43) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fortythreechain_s3;
            fortythreechain_pts[1 + 3 * slot].y = y;
            fortythreechain_pts[2 + 3 * slot].x = 1;
            fortythreechain_pts[2 + 3 * slot].y = y;
            fortythreechain_pts[3 + 3 * slot].x = 0.5;
            fortythreechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fortythreechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fortythreechain_pts);
    var fortythreechain_arcs: [86]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 43) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fortythreechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fortythreechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fortythreechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fortythreechain_count: u32 = 0;
    const fortythreechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fortythreechain_arcs,
        86,
        &fortythreechain_regions,
        &fortythreechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fortythreechain_st);
    try testing.expectEqual(@as(u32, 43), fortythreechain_count);
    try testing.expect(fortythreechain_regions != null);
    if (fortythreechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fortythreechain_slot: u32 = 0;
        while (fortythreechain_slot < 43) : (fortythreechain_slot += 1) {
            try testing.expect(@abs(r[fortythreechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fortythreechain_regions);
    }

    var fortyfourchain_pts: [133]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fortyfourchain_pts.len) : (slot += 1) {
            fortyfourchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fortyfourchain_s3 = @sqrt(3.0);
    fortyfourchain_pts[1].x = 1;
    fortyfourchain_pts[2].x = 0.5;
    fortyfourchain_pts[2].y = fortyfourchain_s3 / 2.0;
    fortyfourchain_pts[3].x = 0.5;
    fortyfourchain_pts[3].y = -fortyfourchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 44) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fortyfourchain_s3;
            fortyfourchain_pts[1 + 3 * slot].y = y;
            fortyfourchain_pts[2 + 3 * slot].x = 1;
            fortyfourchain_pts[2 + 3 * slot].y = y;
            fortyfourchain_pts[3 + 3 * slot].x = 0.5;
            fortyfourchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fortyfourchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fortyfourchain_pts);
    var fortyfourchain_arcs: [88]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 44) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fortyfourchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fortyfourchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fortyfourchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fortyfourchain_count: u32 = 0;
    const fortyfourchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fortyfourchain_arcs,
        88,
        &fortyfourchain_regions,
        &fortyfourchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fortyfourchain_st);
    try testing.expectEqual(@as(u32, 44), fortyfourchain_count);
    try testing.expect(fortyfourchain_regions != null);
    if (fortyfourchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fortyfourchain_slot: u32 = 0;
        while (fortyfourchain_slot < 44) : (fortyfourchain_slot += 1) {
            try testing.expect(@abs(r[fortyfourchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fortyfourchain_regions);
    }

    var fortyfivechain_pts: [136]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fortyfivechain_pts.len) : (slot += 1) {
            fortyfivechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fortyfivechain_s3 = @sqrt(3.0);
    fortyfivechain_pts[1].x = 1;
    fortyfivechain_pts[2].x = 0.5;
    fortyfivechain_pts[2].y = fortyfivechain_s3 / 2.0;
    fortyfivechain_pts[3].x = 0.5;
    fortyfivechain_pts[3].y = -fortyfivechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 45) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fortyfivechain_s3;
            fortyfivechain_pts[1 + 3 * slot].y = y;
            fortyfivechain_pts[2 + 3 * slot].x = 1;
            fortyfivechain_pts[2 + 3 * slot].y = y;
            fortyfivechain_pts[3 + 3 * slot].x = 0.5;
            fortyfivechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fortyfivechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fortyfivechain_pts);
    var fortyfivechain_arcs: [90]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 45) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fortyfivechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fortyfivechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fortyfivechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fortyfivechain_count: u32 = 0;
    const fortyfivechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fortyfivechain_arcs,
        90,
        &fortyfivechain_regions,
        &fortyfivechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fortyfivechain_st);
    try testing.expectEqual(@as(u32, 45), fortyfivechain_count);
    try testing.expect(fortyfivechain_regions != null);
    if (fortyfivechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fortyfivechain_slot: u32 = 0;
        while (fortyfivechain_slot < 45) : (fortyfivechain_slot += 1) {
            try testing.expect(@abs(r[fortyfivechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fortyfivechain_regions);
    }

    var fortysixchain_pts: [139]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fortysixchain_pts.len) : (slot += 1) {
            fortysixchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fortysixchain_s3 = @sqrt(3.0);
    fortysixchain_pts[1].x = 1;
    fortysixchain_pts[2].x = 0.5;
    fortysixchain_pts[2].y = fortysixchain_s3 / 2.0;
    fortysixchain_pts[3].x = 0.5;
    fortysixchain_pts[3].y = -fortysixchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 46) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fortysixchain_s3;
            fortysixchain_pts[1 + 3 * slot].y = y;
            fortysixchain_pts[2 + 3 * slot].x = 1;
            fortysixchain_pts[2 + 3 * slot].y = y;
            fortysixchain_pts[3 + 3 * slot].x = 0.5;
            fortysixchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fortysixchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fortysixchain_pts);
    var fortysixchain_arcs: [92]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 46) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fortysixchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fortysixchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fortysixchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fortysixchain_count: u32 = 0;
    const fortysixchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fortysixchain_arcs,
        92,
        &fortysixchain_regions,
        &fortysixchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fortysixchain_st);
    try testing.expectEqual(@as(u32, 46), fortysixchain_count);
    try testing.expect(fortysixchain_regions != null);
    if (fortysixchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fortysixchain_slot: u32 = 0;
        while (fortysixchain_slot < 46) : (fortysixchain_slot += 1) {
            try testing.expect(@abs(r[fortysixchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fortysixchain_regions);
    }

    var fortysevenchain_pts: [142]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fortysevenchain_pts.len) : (slot += 1) {
            fortysevenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fortysevenchain_s3 = @sqrt(3.0);
    fortysevenchain_pts[1].x = 1;
    fortysevenchain_pts[2].x = 0.5;
    fortysevenchain_pts[2].y = fortysevenchain_s3 / 2.0;
    fortysevenchain_pts[3].x = 0.5;
    fortysevenchain_pts[3].y = -fortysevenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 47) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fortysevenchain_s3;
            fortysevenchain_pts[1 + 3 * slot].y = y;
            fortysevenchain_pts[2 + 3 * slot].x = 1;
            fortysevenchain_pts[2 + 3 * slot].y = y;
            fortysevenchain_pts[3 + 3 * slot].x = 0.5;
            fortysevenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fortysevenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fortysevenchain_pts);
    var fortysevenchain_arcs: [94]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 47) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fortysevenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fortysevenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fortysevenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fortysevenchain_count: u32 = 0;
    const fortysevenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fortysevenchain_arcs,
        94,
        &fortysevenchain_regions,
        &fortysevenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fortysevenchain_st);
    try testing.expectEqual(@as(u32, 47), fortysevenchain_count);
    try testing.expect(fortysevenchain_regions != null);
    if (fortysevenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fortysevenchain_slot: u32 = 0;
        while (fortysevenchain_slot < 47) : (fortysevenchain_slot += 1) {
            try testing.expect(@abs(r[fortysevenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fortysevenchain_regions);
    }

    var fortyeightchain_pts: [145]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fortyeightchain_pts.len) : (slot += 1) {
            fortyeightchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fortyeightchain_s3 = @sqrt(3.0);
    fortyeightchain_pts[1].x = 1;
    fortyeightchain_pts[2].x = 0.5;
    fortyeightchain_pts[2].y = fortyeightchain_s3 / 2.0;
    fortyeightchain_pts[3].x = 0.5;
    fortyeightchain_pts[3].y = -fortyeightchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 48) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fortyeightchain_s3;
            fortyeightchain_pts[1 + 3 * slot].y = y;
            fortyeightchain_pts[2 + 3 * slot].x = 1;
            fortyeightchain_pts[2 + 3 * slot].y = y;
            fortyeightchain_pts[3 + 3 * slot].x = 0.5;
            fortyeightchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fortyeightchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fortyeightchain_pts);
    var fortyeightchain_arcs: [96]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 48) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fortyeightchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fortyeightchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fortyeightchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fortyeightchain_count: u32 = 0;
    const fortyeightchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fortyeightchain_arcs,
        96,
        &fortyeightchain_regions,
        &fortyeightchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fortyeightchain_st);
    try testing.expectEqual(@as(u32, 48), fortyeightchain_count);
    try testing.expect(fortyeightchain_regions != null);
    if (fortyeightchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fortyeightchain_slot: u32 = 0;
        while (fortyeightchain_slot < 48) : (fortyeightchain_slot += 1) {
            try testing.expect(@abs(r[fortyeightchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fortyeightchain_regions);
    }

    var fortyninechain_pts: [148]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fortyninechain_pts.len) : (slot += 1) {
            fortyninechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fortyninechain_s3 = @sqrt(3.0);
    fortyninechain_pts[1].x = 1;
    fortyninechain_pts[2].x = 0.5;
    fortyninechain_pts[2].y = fortyninechain_s3 / 2.0;
    fortyninechain_pts[3].x = 0.5;
    fortyninechain_pts[3].y = -fortyninechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 49) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fortyninechain_s3;
            fortyninechain_pts[1 + 3 * slot].y = y;
            fortyninechain_pts[2 + 3 * slot].x = 1;
            fortyninechain_pts[2 + 3 * slot].y = y;
            fortyninechain_pts[3 + 3 * slot].x = 0.5;
            fortyninechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fortyninechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fortyninechain_pts);
    var fortyninechain_arcs: [98]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 49) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fortyninechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fortyninechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fortyninechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fortyninechain_count: u32 = 0;
    const fortyninechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fortyninechain_arcs,
        98,
        &fortyninechain_regions,
        &fortyninechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fortyninechain_st);
    try testing.expectEqual(@as(u32, 49), fortyninechain_count);
    try testing.expect(fortyninechain_regions != null);
    if (fortyninechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fortyninechain_slot: u32 = 0;
        while (fortyninechain_slot < 49) : (fortyninechain_slot += 1) {
            try testing.expect(@abs(r[fortyninechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fortyninechain_regions);
    }

    var fiftychain_pts: [151]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fiftychain_pts.len) : (slot += 1) {
            fiftychain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fiftychain_s3 = @sqrt(3.0);
    fiftychain_pts[1].x = 1;
    fiftychain_pts[2].x = 0.5;
    fiftychain_pts[2].y = fiftychain_s3 / 2.0;
    fiftychain_pts[3].x = 0.5;
    fiftychain_pts[3].y = -fiftychain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 50) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fiftychain_s3;
            fiftychain_pts[1 + 3 * slot].y = y;
            fiftychain_pts[2 + 3 * slot].x = 1;
            fiftychain_pts[2 + 3 * slot].y = y;
            fiftychain_pts[3 + 3 * slot].x = 0.5;
            fiftychain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fiftychain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fiftychain_pts);
    var fiftychain_arcs: [100]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 50) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fiftychain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fiftychain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fiftychain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fiftychain_count: u32 = 0;
    const fiftychain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fiftychain_arcs,
        100,
        &fiftychain_regions,
        &fiftychain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fiftychain_st);
    try testing.expectEqual(@as(u32, 50), fiftychain_count);
    try testing.expect(fiftychain_regions != null);
    if (fiftychain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fiftychain_slot: u32 = 0;
        while (fiftychain_slot < 50) : (fiftychain_slot += 1) {
            try testing.expect(@abs(r[fiftychain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fiftychain_regions);
    }

    var fiftyonechain_pts: [154]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fiftyonechain_pts.len) : (slot += 1) {
            fiftyonechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fiftyonechain_s3 = @sqrt(3.0);
    fiftyonechain_pts[1].x = 1;
    fiftyonechain_pts[2].x = 0.5;
    fiftyonechain_pts[2].y = fiftyonechain_s3 / 2.0;
    fiftyonechain_pts[3].x = 0.5;
    fiftyonechain_pts[3].y = -fiftyonechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 51) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fiftyonechain_s3;
            fiftyonechain_pts[1 + 3 * slot].y = y;
            fiftyonechain_pts[2 + 3 * slot].x = 1;
            fiftyonechain_pts[2 + 3 * slot].y = y;
            fiftyonechain_pts[3 + 3 * slot].x = 0.5;
            fiftyonechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fiftyonechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fiftyonechain_pts);
    var fiftyonechain_arcs: [102]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 51) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fiftyonechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fiftyonechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fiftyonechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fiftyonechain_count: u32 = 0;
    const fiftyonechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fiftyonechain_arcs,
        102,
        &fiftyonechain_regions,
        &fiftyonechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fiftyonechain_st);
    try testing.expectEqual(@as(u32, 51), fiftyonechain_count);
    try testing.expect(fiftyonechain_regions != null);
    if (fiftyonechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fiftyonechain_slot: u32 = 0;
        while (fiftyonechain_slot < 51) : (fiftyonechain_slot += 1) {
            try testing.expect(@abs(r[fiftyonechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fiftyonechain_regions);
    }

    var fiftytwochain_pts: [157]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fiftytwochain_pts.len) : (slot += 1) {
            fiftytwochain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fiftytwochain_s3 = @sqrt(3.0);
    fiftytwochain_pts[1].x = 1;
    fiftytwochain_pts[2].x = 0.5;
    fiftytwochain_pts[2].y = fiftytwochain_s3 / 2.0;
    fiftytwochain_pts[3].x = 0.5;
    fiftytwochain_pts[3].y = -fiftytwochain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 52) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fiftytwochain_s3;
            fiftytwochain_pts[1 + 3 * slot].y = y;
            fiftytwochain_pts[2 + 3 * slot].x = 1;
            fiftytwochain_pts[2 + 3 * slot].y = y;
            fiftytwochain_pts[3 + 3 * slot].x = 0.5;
            fiftytwochain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fiftytwochain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fiftytwochain_pts);
    var fiftytwochain_arcs: [104]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 52) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fiftytwochain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fiftytwochain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fiftytwochain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fiftytwochain_count: u32 = 0;
    const fiftytwochain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fiftytwochain_arcs,
        104,
        &fiftytwochain_regions,
        &fiftytwochain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fiftytwochain_st);
    try testing.expectEqual(@as(u32, 52), fiftytwochain_count);
    try testing.expect(fiftytwochain_regions != null);
    if (fiftytwochain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fiftytwochain_slot: u32 = 0;
        while (fiftytwochain_slot < 52) : (fiftytwochain_slot += 1) {
            try testing.expect(@abs(r[fiftytwochain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fiftytwochain_regions);
    }

    var fiftythreechain_pts: [160]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fiftythreechain_pts.len) : (slot += 1) {
            fiftythreechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fiftythreechain_s3 = @sqrt(3.0);
    fiftythreechain_pts[1].x = 1;
    fiftythreechain_pts[2].x = 0.5;
    fiftythreechain_pts[2].y = fiftythreechain_s3 / 2.0;
    fiftythreechain_pts[3].x = 0.5;
    fiftythreechain_pts[3].y = -fiftythreechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 53) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fiftythreechain_s3;
            fiftythreechain_pts[1 + 3 * slot].y = y;
            fiftythreechain_pts[2 + 3 * slot].x = 1;
            fiftythreechain_pts[2 + 3 * slot].y = y;
            fiftythreechain_pts[3 + 3 * slot].x = 0.5;
            fiftythreechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fiftythreechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fiftythreechain_pts);
    var fiftythreechain_arcs: [106]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 53) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fiftythreechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fiftythreechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fiftythreechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fiftythreechain_count: u32 = 0;
    const fiftythreechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fiftythreechain_arcs,
        106,
        &fiftythreechain_regions,
        &fiftythreechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fiftythreechain_st);
    try testing.expectEqual(@as(u32, 53), fiftythreechain_count);
    try testing.expect(fiftythreechain_regions != null);
    if (fiftythreechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fiftythreechain_slot: u32 = 0;
        while (fiftythreechain_slot < 53) : (fiftythreechain_slot += 1) {
            try testing.expect(@abs(r[fiftythreechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fiftythreechain_regions);
    }

    var fiftyfourchain_pts: [163]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fiftyfourchain_pts.len) : (slot += 1) {
            fiftyfourchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fiftyfourchain_s3 = @sqrt(3.0);
    fiftyfourchain_pts[1].x = 1;
    fiftyfourchain_pts[2].x = 0.5;
    fiftyfourchain_pts[2].y = fiftyfourchain_s3 / 2.0;
    fiftyfourchain_pts[3].x = 0.5;
    fiftyfourchain_pts[3].y = -fiftyfourchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 54) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fiftyfourchain_s3;
            fiftyfourchain_pts[1 + 3 * slot].y = y;
            fiftyfourchain_pts[2 + 3 * slot].x = 1;
            fiftyfourchain_pts[2 + 3 * slot].y = y;
            fiftyfourchain_pts[3 + 3 * slot].x = 0.5;
            fiftyfourchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fiftyfourchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fiftyfourchain_pts);
    var fiftyfourchain_arcs: [108]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 54) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fiftyfourchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fiftyfourchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fiftyfourchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fiftyfourchain_count: u32 = 0;
    const fiftyfourchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fiftyfourchain_arcs,
        108,
        &fiftyfourchain_regions,
        &fiftyfourchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fiftyfourchain_st);
    try testing.expectEqual(@as(u32, 54), fiftyfourchain_count);
    try testing.expect(fiftyfourchain_regions != null);
    if (fiftyfourchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fiftyfourchain_slot: u32 = 0;
        while (fiftyfourchain_slot < 54) : (fiftyfourchain_slot += 1) {
            try testing.expect(@abs(r[fiftyfourchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fiftyfourchain_regions);
    }

    var fiftyfivechain_pts: [166]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fiftyfivechain_pts.len) : (slot += 1) {
            fiftyfivechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fiftyfivechain_s3 = @sqrt(3.0);
    fiftyfivechain_pts[1].x = 1;
    fiftyfivechain_pts[2].x = 0.5;
    fiftyfivechain_pts[2].y = fiftyfivechain_s3 / 2.0;
    fiftyfivechain_pts[3].x = 0.5;
    fiftyfivechain_pts[3].y = -fiftyfivechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 55) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fiftyfivechain_s3;
            fiftyfivechain_pts[1 + 3 * slot].y = y;
            fiftyfivechain_pts[2 + 3 * slot].x = 1;
            fiftyfivechain_pts[2 + 3 * slot].y = y;
            fiftyfivechain_pts[3 + 3 * slot].x = 0.5;
            fiftyfivechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fiftyfivechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fiftyfivechain_pts);
    var fiftyfivechain_arcs: [110]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 55) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fiftyfivechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fiftyfivechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fiftyfivechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fiftyfivechain_count: u32 = 0;
    const fiftyfivechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fiftyfivechain_arcs,
        110,
        &fiftyfivechain_regions,
        &fiftyfivechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fiftyfivechain_st);
    try testing.expectEqual(@as(u32, 55), fiftyfivechain_count);
    try testing.expect(fiftyfivechain_regions != null);
    if (fiftyfivechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fiftyfivechain_slot: u32 = 0;
        while (fiftyfivechain_slot < 55) : (fiftyfivechain_slot += 1) {
            try testing.expect(@abs(r[fiftyfivechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fiftyfivechain_regions);
    }

    var fiftysixchain_pts: [169]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fiftysixchain_pts.len) : (slot += 1) {
            fiftysixchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fiftysixchain_s3 = @sqrt(3.0);
    fiftysixchain_pts[1].x = 1;
    fiftysixchain_pts[2].x = 0.5;
    fiftysixchain_pts[2].y = fiftysixchain_s3 / 2.0;
    fiftysixchain_pts[3].x = 0.5;
    fiftysixchain_pts[3].y = -fiftysixchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 56) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fiftysixchain_s3;
            fiftysixchain_pts[1 + 3 * slot].y = y;
            fiftysixchain_pts[2 + 3 * slot].x = 1;
            fiftysixchain_pts[2 + 3 * slot].y = y;
            fiftysixchain_pts[3 + 3 * slot].x = 0.5;
            fiftysixchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fiftysixchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fiftysixchain_pts);
    var fiftysixchain_arcs: [112]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 56) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fiftysixchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fiftysixchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fiftysixchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fiftysixchain_count: u32 = 0;
    const fiftysixchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fiftysixchain_arcs,
        112,
        &fiftysixchain_regions,
        &fiftysixchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fiftysixchain_st);
    try testing.expectEqual(@as(u32, 56), fiftysixchain_count);
    try testing.expect(fiftysixchain_regions != null);
    if (fiftysixchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fiftysixchain_slot: u32 = 0;
        while (fiftysixchain_slot < 56) : (fiftysixchain_slot += 1) {
            try testing.expect(@abs(r[fiftysixchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fiftysixchain_regions);
    }

    var fiftysevenchain_pts: [172]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fiftysevenchain_pts.len) : (slot += 1) {
            fiftysevenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fiftysevenchain_s3 = @sqrt(3.0);
    fiftysevenchain_pts[1].x = 1;
    fiftysevenchain_pts[2].x = 0.5;
    fiftysevenchain_pts[2].y = fiftysevenchain_s3 / 2.0;
    fiftysevenchain_pts[3].x = 0.5;
    fiftysevenchain_pts[3].y = -fiftysevenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 57) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fiftysevenchain_s3;
            fiftysevenchain_pts[1 + 3 * slot].y = y;
            fiftysevenchain_pts[2 + 3 * slot].x = 1;
            fiftysevenchain_pts[2 + 3 * slot].y = y;
            fiftysevenchain_pts[3 + 3 * slot].x = 0.5;
            fiftysevenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fiftysevenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fiftysevenchain_pts);
    var fiftysevenchain_arcs: [114]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 57) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fiftysevenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fiftysevenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fiftysevenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fiftysevenchain_count: u32 = 0;
    const fiftysevenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fiftysevenchain_arcs,
        114,
        &fiftysevenchain_regions,
        &fiftysevenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fiftysevenchain_st);
    try testing.expectEqual(@as(u32, 57), fiftysevenchain_count);
    try testing.expect(fiftysevenchain_regions != null);
    if (fiftysevenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fiftysevenchain_slot: u32 = 0;
        while (fiftysevenchain_slot < 57) : (fiftysevenchain_slot += 1) {
            try testing.expect(@abs(r[fiftysevenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fiftysevenchain_regions);
    }

    var fiftyeightchain_pts: [175]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fiftyeightchain_pts.len) : (slot += 1) {
            fiftyeightchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fiftyeightchain_s3 = @sqrt(3.0);
    fiftyeightchain_pts[1].x = 1;
    fiftyeightchain_pts[2].x = 0.5;
    fiftyeightchain_pts[2].y = fiftyeightchain_s3 / 2.0;
    fiftyeightchain_pts[3].x = 0.5;
    fiftyeightchain_pts[3].y = -fiftyeightchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 58) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fiftyeightchain_s3;
            fiftyeightchain_pts[1 + 3 * slot].y = y;
            fiftyeightchain_pts[2 + 3 * slot].x = 1;
            fiftyeightchain_pts[2 + 3 * slot].y = y;
            fiftyeightchain_pts[3 + 3 * slot].x = 0.5;
            fiftyeightchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fiftyeightchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fiftyeightchain_pts);
    var fiftyeightchain_arcs: [116]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 58) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fiftyeightchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fiftyeightchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fiftyeightchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fiftyeightchain_count: u32 = 0;
    const fiftyeightchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fiftyeightchain_arcs,
        116,
        &fiftyeightchain_regions,
        &fiftyeightchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fiftyeightchain_st);
    try testing.expectEqual(@as(u32, 58), fiftyeightchain_count);
    try testing.expect(fiftyeightchain_regions != null);
    if (fiftyeightchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fiftyeightchain_slot: u32 = 0;
        while (fiftyeightchain_slot < 58) : (fiftyeightchain_slot += 1) {
            try testing.expect(@abs(r[fiftyeightchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fiftyeightchain_regions);
    }

    var fiftyninechain_pts: [178]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < fiftyninechain_pts.len) : (slot += 1) {
            fiftyninechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const fiftyninechain_s3 = @sqrt(3.0);
    fiftyninechain_pts[1].x = 1;
    fiftyninechain_pts[2].x = 0.5;
    fiftyninechain_pts[2].y = fiftyninechain_s3 / 2.0;
    fiftyninechain_pts[3].x = 0.5;
    fiftyninechain_pts[3].y = -fiftyninechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 59) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * fiftyninechain_s3;
            fiftyninechain_pts[1 + 3 * slot].y = y;
            fiftyninechain_pts[2 + 3 * slot].x = 1;
            fiftyninechain_pts[2 + 3 * slot].y = y;
            fiftyninechain_pts[3 + 3 * slot].x = 0.5;
            fiftyninechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * fiftyninechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&fiftyninechain_pts);
    var fiftyninechain_arcs: [118]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 59) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            fiftyninechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            fiftyninechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var fiftyninechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var fiftyninechain_count: u32 = 0;
    const fiftyninechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &fiftyninechain_arcs,
        118,
        &fiftyninechain_regions,
        &fiftyninechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, fiftyninechain_st);
    try testing.expectEqual(@as(u32, 59), fiftyninechain_count);
    try testing.expect(fiftyninechain_regions != null);
    if (fiftyninechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var fiftyninechain_slot: u32 = 0;
        while (fiftyninechain_slot < 59) : (fiftyninechain_slot += 1) {
            try testing.expect(@abs(r[fiftyninechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(fiftyninechain_regions);
    }

    var sixtychain_pts: [181]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < sixtychain_pts.len) : (slot += 1) {
            sixtychain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const sixtychain_s3 = @sqrt(3.0);
    sixtychain_pts[1].x = 1;
    sixtychain_pts[2].x = 0.5;
    sixtychain_pts[2].y = sixtychain_s3 / 2.0;
    sixtychain_pts[3].x = 0.5;
    sixtychain_pts[3].y = -sixtychain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 60) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * sixtychain_s3;
            sixtychain_pts[1 + 3 * slot].y = y;
            sixtychain_pts[2 + 3 * slot].x = 1;
            sixtychain_pts[2 + 3 * slot].y = y;
            sixtychain_pts[3 + 3 * slot].x = 0.5;
            sixtychain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * sixtychain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&sixtychain_pts);
    var sixtychain_arcs: [120]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 60) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            sixtychain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            sixtychain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var sixtychain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixtychain_count: u32 = 0;
    const sixtychain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sixtychain_arcs,
        120,
        &sixtychain_regions,
        &sixtychain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixtychain_st);
    try testing.expectEqual(@as(u32, 60), sixtychain_count);
    try testing.expect(sixtychain_regions != null);
    if (sixtychain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sixtychain_slot: u32 = 0;
        while (sixtychain_slot < 60) : (sixtychain_slot += 1) {
            try testing.expect(@abs(r[sixtychain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sixtychain_regions);
    }

    var sixtyonechain_pts: [184]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < sixtyonechain_pts.len) : (slot += 1) {
            sixtyonechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const sixtyonechain_s3 = @sqrt(3.0);
    sixtyonechain_pts[1].x = 1;
    sixtyonechain_pts[2].x = 0.5;
    sixtyonechain_pts[2].y = sixtyonechain_s3 / 2.0;
    sixtyonechain_pts[3].x = 0.5;
    sixtyonechain_pts[3].y = -sixtyonechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 61) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * sixtyonechain_s3;
            sixtyonechain_pts[1 + 3 * slot].y = y;
            sixtyonechain_pts[2 + 3 * slot].x = 1;
            sixtyonechain_pts[2 + 3 * slot].y = y;
            sixtyonechain_pts[3 + 3 * slot].x = 0.5;
            sixtyonechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * sixtyonechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&sixtyonechain_pts);
    var sixtyonechain_arcs: [122]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 61) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            sixtyonechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            sixtyonechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var sixtyonechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixtyonechain_count: u32 = 0;
    const sixtyonechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sixtyonechain_arcs,
        122,
        &sixtyonechain_regions,
        &sixtyonechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixtyonechain_st);
    try testing.expectEqual(@as(u32, 61), sixtyonechain_count);
    try testing.expect(sixtyonechain_regions != null);
    if (sixtyonechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sixtyonechain_slot: u32 = 0;
        while (sixtyonechain_slot < 61) : (sixtyonechain_slot += 1) {
            try testing.expect(@abs(r[sixtyonechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sixtyonechain_regions);
    }

    var sixtytwochain_pts: [187]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < sixtytwochain_pts.len) : (slot += 1) {
            sixtytwochain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const sixtytwochain_s3 = @sqrt(3.0);
    sixtytwochain_pts[1].x = 1;
    sixtytwochain_pts[2].x = 0.5;
    sixtytwochain_pts[2].y = sixtytwochain_s3 / 2.0;
    sixtytwochain_pts[3].x = 0.5;
    sixtytwochain_pts[3].y = -sixtytwochain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 62) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * sixtytwochain_s3;
            sixtytwochain_pts[1 + 3 * slot].y = y;
            sixtytwochain_pts[2 + 3 * slot].x = 1;
            sixtytwochain_pts[2 + 3 * slot].y = y;
            sixtytwochain_pts[3 + 3 * slot].x = 0.5;
            sixtytwochain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * sixtytwochain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&sixtytwochain_pts);
    var sixtytwochain_arcs: [124]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 62) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            sixtytwochain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            sixtytwochain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var sixtytwochain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixtytwochain_count: u32 = 0;
    const sixtytwochain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sixtytwochain_arcs,
        124,
        &sixtytwochain_regions,
        &sixtytwochain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixtytwochain_st);
    try testing.expectEqual(@as(u32, 62), sixtytwochain_count);
    try testing.expect(sixtytwochain_regions != null);
    if (sixtytwochain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sixtytwochain_slot: u32 = 0;
        while (sixtytwochain_slot < 62) : (sixtytwochain_slot += 1) {
            try testing.expect(@abs(r[sixtytwochain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sixtytwochain_regions);
    }

    var sixtythreechain_pts: [190]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < sixtythreechain_pts.len) : (slot += 1) {
            sixtythreechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const sixtythreechain_s3 = @sqrt(3.0);
    sixtythreechain_pts[1].x = 1;
    sixtythreechain_pts[2].x = 0.5;
    sixtythreechain_pts[2].y = sixtythreechain_s3 / 2.0;
    sixtythreechain_pts[3].x = 0.5;
    sixtythreechain_pts[3].y = -sixtythreechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 63) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * sixtythreechain_s3;
            sixtythreechain_pts[1 + 3 * slot].y = y;
            sixtythreechain_pts[2 + 3 * slot].x = 1;
            sixtythreechain_pts[2 + 3 * slot].y = y;
            sixtythreechain_pts[3 + 3 * slot].x = 0.5;
            sixtythreechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * sixtythreechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&sixtythreechain_pts);
    var sixtythreechain_arcs: [126]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 63) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            sixtythreechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            sixtythreechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var sixtythreechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixtythreechain_count: u32 = 0;
    const sixtythreechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sixtythreechain_arcs,
        126,
        &sixtythreechain_regions,
        &sixtythreechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixtythreechain_st);
    try testing.expectEqual(@as(u32, 63), sixtythreechain_count);
    try testing.expect(sixtythreechain_regions != null);
    if (sixtythreechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sixtythreechain_slot: u32 = 0;
        while (sixtythreechain_slot < 63) : (sixtythreechain_slot += 1) {
            try testing.expect(@abs(r[sixtythreechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sixtythreechain_regions);
    }

    var sixtyfourchain_pts: [193]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < sixtyfourchain_pts.len) : (slot += 1) {
            sixtyfourchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const sixtyfourchain_s3 = @sqrt(3.0);
    sixtyfourchain_pts[1].x = 1;
    sixtyfourchain_pts[2].x = 0.5;
    sixtyfourchain_pts[2].y = sixtyfourchain_s3 / 2.0;
    sixtyfourchain_pts[3].x = 0.5;
    sixtyfourchain_pts[3].y = -sixtyfourchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 64) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * sixtyfourchain_s3;
            sixtyfourchain_pts[1 + 3 * slot].y = y;
            sixtyfourchain_pts[2 + 3 * slot].x = 1;
            sixtyfourchain_pts[2 + 3 * slot].y = y;
            sixtyfourchain_pts[3 + 3 * slot].x = 0.5;
            sixtyfourchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * sixtyfourchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&sixtyfourchain_pts);
    var sixtyfourchain_arcs: [128]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 64) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            sixtyfourchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            sixtyfourchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var sixtyfourchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixtyfourchain_count: u32 = 0;
    const sixtyfourchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sixtyfourchain_arcs,
        128,
        &sixtyfourchain_regions,
        &sixtyfourchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixtyfourchain_st);
    try testing.expectEqual(@as(u32, 64), sixtyfourchain_count);
    try testing.expect(sixtyfourchain_regions != null);
    if (sixtyfourchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sixtyfourchain_slot: u32 = 0;
        while (sixtyfourchain_slot < 64) : (sixtyfourchain_slot += 1) {
            try testing.expect(@abs(r[sixtyfourchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sixtyfourchain_regions);
    }

    var sixtyfivechain_pts: [196]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < sixtyfivechain_pts.len) : (slot += 1) {
            sixtyfivechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const sixtyfivechain_s3 = @sqrt(3.0);
    sixtyfivechain_pts[1].x = 1;
    sixtyfivechain_pts[2].x = 0.5;
    sixtyfivechain_pts[2].y = sixtyfivechain_s3 / 2.0;
    sixtyfivechain_pts[3].x = 0.5;
    sixtyfivechain_pts[3].y = -sixtyfivechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 65) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * sixtyfivechain_s3;
            sixtyfivechain_pts[1 + 3 * slot].y = y;
            sixtyfivechain_pts[2 + 3 * slot].x = 1;
            sixtyfivechain_pts[2 + 3 * slot].y = y;
            sixtyfivechain_pts[3 + 3 * slot].x = 0.5;
            sixtyfivechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * sixtyfivechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&sixtyfivechain_pts);
    var sixtyfivechain_arcs: [130]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 65) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            sixtyfivechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            sixtyfivechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var sixtyfivechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixtyfivechain_count: u32 = 0;
    const sixtyfivechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sixtyfivechain_arcs,
        130,
        &sixtyfivechain_regions,
        &sixtyfivechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixtyfivechain_st);
    try testing.expectEqual(@as(u32, 65), sixtyfivechain_count);
    try testing.expect(sixtyfivechain_regions != null);
    if (sixtyfivechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sixtyfivechain_slot: u32 = 0;
        while (sixtyfivechain_slot < 65) : (sixtyfivechain_slot += 1) {
            try testing.expect(@abs(r[sixtyfivechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sixtyfivechain_regions);
    }

    var sixtysixchain_pts: [199]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < sixtysixchain_pts.len) : (slot += 1) {
            sixtysixchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const sixtysixchain_s3 = @sqrt(3.0);
    sixtysixchain_pts[1].x = 1;
    sixtysixchain_pts[2].x = 0.5;
    sixtysixchain_pts[2].y = sixtysixchain_s3 / 2.0;
    sixtysixchain_pts[3].x = 0.5;
    sixtysixchain_pts[3].y = -sixtysixchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 66) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * sixtysixchain_s3;
            sixtysixchain_pts[1 + 3 * slot].y = y;
            sixtysixchain_pts[2 + 3 * slot].x = 1;
            sixtysixchain_pts[2 + 3 * slot].y = y;
            sixtysixchain_pts[3 + 3 * slot].x = 0.5;
            sixtysixchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * sixtysixchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&sixtysixchain_pts);
    var sixtysixchain_arcs: [132]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 66) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            sixtysixchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            sixtysixchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var sixtysixchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixtysixchain_count: u32 = 0;
    const sixtysixchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sixtysixchain_arcs,
        132,
        &sixtysixchain_regions,
        &sixtysixchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixtysixchain_st);
    try testing.expectEqual(@as(u32, 66), sixtysixchain_count);
    try testing.expect(sixtysixchain_regions != null);
    if (sixtysixchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sixtysixchain_slot: u32 = 0;
        while (sixtysixchain_slot < 66) : (sixtysixchain_slot += 1) {
            try testing.expect(@abs(r[sixtysixchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sixtysixchain_regions);
    }

    var sixtysevenchain_pts: [202]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < sixtysevenchain_pts.len) : (slot += 1) {
            sixtysevenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const sixtysevenchain_s3 = @sqrt(3.0);
    sixtysevenchain_pts[1].x = 1;
    sixtysevenchain_pts[2].x = 0.5;
    sixtysevenchain_pts[2].y = sixtysevenchain_s3 / 2.0;
    sixtysevenchain_pts[3].x = 0.5;
    sixtysevenchain_pts[3].y = -sixtysevenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 67) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * sixtysevenchain_s3;
            sixtysevenchain_pts[1 + 3 * slot].y = y;
            sixtysevenchain_pts[2 + 3 * slot].x = 1;
            sixtysevenchain_pts[2 + 3 * slot].y = y;
            sixtysevenchain_pts[3 + 3 * slot].x = 0.5;
            sixtysevenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * sixtysevenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&sixtysevenchain_pts);
    var sixtysevenchain_arcs: [134]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 67) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            sixtysevenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            sixtysevenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var sixtysevenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixtysevenchain_count: u32 = 0;
    const sixtysevenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sixtysevenchain_arcs,
        134,
        &sixtysevenchain_regions,
        &sixtysevenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixtysevenchain_st);
    try testing.expectEqual(@as(u32, 67), sixtysevenchain_count);
    try testing.expect(sixtysevenchain_regions != null);
    if (sixtysevenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sixtysevenchain_slot: u32 = 0;
        while (sixtysevenchain_slot < 67) : (sixtysevenchain_slot += 1) {
            try testing.expect(@abs(r[sixtysevenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sixtysevenchain_regions);
    }

    var sixtyeightchain_pts: [205]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < sixtyeightchain_pts.len) : (slot += 1) {
            sixtyeightchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const sixtyeightchain_s3 = @sqrt(3.0);
    sixtyeightchain_pts[1].x = 1;
    sixtyeightchain_pts[2].x = 0.5;
    sixtyeightchain_pts[2].y = sixtyeightchain_s3 / 2.0;
    sixtyeightchain_pts[3].x = 0.5;
    sixtyeightchain_pts[3].y = -sixtyeightchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 68) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * sixtyeightchain_s3;
            sixtyeightchain_pts[1 + 3 * slot].y = y;
            sixtyeightchain_pts[2 + 3 * slot].x = 1;
            sixtyeightchain_pts[2 + 3 * slot].y = y;
            sixtyeightchain_pts[3 + 3 * slot].x = 0.5;
            sixtyeightchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * sixtyeightchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&sixtyeightchain_pts);
    var sixtyeightchain_arcs: [136]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 68) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            sixtyeightchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            sixtyeightchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var sixtyeightchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixtyeightchain_count: u32 = 0;
    const sixtyeightchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sixtyeightchain_arcs,
        136,
        &sixtyeightchain_regions,
        &sixtyeightchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixtyeightchain_st);
    try testing.expectEqual(@as(u32, 68), sixtyeightchain_count);
    try testing.expect(sixtyeightchain_regions != null);
    if (sixtyeightchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sixtyeightchain_slot: u32 = 0;
        while (sixtyeightchain_slot < 68) : (sixtyeightchain_slot += 1) {
            try testing.expect(@abs(r[sixtyeightchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sixtyeightchain_regions);
    }

    var sixtyninechain_pts: [208]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < sixtyninechain_pts.len) : (slot += 1) {
            sixtyninechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const sixtyninechain_s3 = @sqrt(3.0);
    sixtyninechain_pts[1].x = 1;
    sixtyninechain_pts[2].x = 0.5;
    sixtyninechain_pts[2].y = sixtyninechain_s3 / 2.0;
    sixtyninechain_pts[3].x = 0.5;
    sixtyninechain_pts[3].y = -sixtyninechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 69) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * sixtyninechain_s3;
            sixtyninechain_pts[1 + 3 * slot].y = y;
            sixtyninechain_pts[2 + 3 * slot].x = 1;
            sixtyninechain_pts[2 + 3 * slot].y = y;
            sixtyninechain_pts[3 + 3 * slot].x = 0.5;
            sixtyninechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * sixtyninechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&sixtyninechain_pts);
    var sixtyninechain_arcs: [138]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 69) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            sixtyninechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            sixtyninechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var sixtyninechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var sixtyninechain_count: u32 = 0;
    const sixtyninechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &sixtyninechain_arcs,
        138,
        &sixtyninechain_regions,
        &sixtyninechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, sixtyninechain_st);
    try testing.expectEqual(@as(u32, 69), sixtyninechain_count);
    try testing.expect(sixtyninechain_regions != null);
    if (sixtyninechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var sixtyninechain_slot: u32 = 0;
        while (sixtyninechain_slot < 69) : (sixtyninechain_slot += 1) {
            try testing.expect(@abs(r[sixtyninechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(sixtyninechain_regions);
    }

    var seventychain_pts: [211]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < seventychain_pts.len) : (slot += 1) {
            seventychain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const seventychain_s3 = @sqrt(3.0);
    seventychain_pts[1].x = 1;
    seventychain_pts[2].x = 0.5;
    seventychain_pts[2].y = seventychain_s3 / 2.0;
    seventychain_pts[3].x = 0.5;
    seventychain_pts[3].y = -seventychain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 70) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * seventychain_s3;
            seventychain_pts[1 + 3 * slot].y = y;
            seventychain_pts[2 + 3 * slot].x = 1;
            seventychain_pts[2 + 3 * slot].y = y;
            seventychain_pts[3 + 3 * slot].x = 0.5;
            seventychain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * seventychain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&seventychain_pts);
    var seventychain_arcs: [140]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 70) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            seventychain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            seventychain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var seventychain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var seventychain_count: u32 = 0;
    const seventychain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &seventychain_arcs,
        140,
        &seventychain_regions,
        &seventychain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, seventychain_st);
    try testing.expectEqual(@as(u32, 70), seventychain_count);
    try testing.expect(seventychain_regions != null);
    if (seventychain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var seventychain_slot: u32 = 0;
        while (seventychain_slot < 70) : (seventychain_slot += 1) {
            try testing.expect(@abs(r[seventychain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(seventychain_regions);
    }

    var seventyonechain_pts: [214]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < seventyonechain_pts.len) : (slot += 1) {
            seventyonechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const seventyonechain_s3 = @sqrt(3.0);
    seventyonechain_pts[1].x = 1;
    seventyonechain_pts[2].x = 0.5;
    seventyonechain_pts[2].y = seventyonechain_s3 / 2.0;
    seventyonechain_pts[3].x = 0.5;
    seventyonechain_pts[3].y = -seventyonechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 71) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * seventyonechain_s3;
            seventyonechain_pts[1 + 3 * slot].y = y;
            seventyonechain_pts[2 + 3 * slot].x = 1;
            seventyonechain_pts[2 + 3 * slot].y = y;
            seventyonechain_pts[3 + 3 * slot].x = 0.5;
            seventyonechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * seventyonechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&seventyonechain_pts);
    var seventyonechain_arcs: [142]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 71) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            seventyonechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            seventyonechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var seventyonechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var seventyonechain_count: u32 = 0;
    const seventyonechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &seventyonechain_arcs,
        142,
        &seventyonechain_regions,
        &seventyonechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, seventyonechain_st);
    try testing.expectEqual(@as(u32, 71), seventyonechain_count);
    try testing.expect(seventyonechain_regions != null);
    if (seventyonechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var seventyonechain_slot: u32 = 0;
        while (seventyonechain_slot < 71) : (seventyonechain_slot += 1) {
            try testing.expect(@abs(r[seventyonechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(seventyonechain_regions);
    }

    var seventytwochain_pts: [217]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < seventytwochain_pts.len) : (slot += 1) {
            seventytwochain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const seventytwochain_s3 = @sqrt(3.0);
    seventytwochain_pts[1].x = 1;
    seventytwochain_pts[2].x = 0.5;
    seventytwochain_pts[2].y = seventytwochain_s3 / 2.0;
    seventytwochain_pts[3].x = 0.5;
    seventytwochain_pts[3].y = -seventytwochain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 72) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * seventytwochain_s3;
            seventytwochain_pts[1 + 3 * slot].y = y;
            seventytwochain_pts[2 + 3 * slot].x = 1;
            seventytwochain_pts[2 + 3 * slot].y = y;
            seventytwochain_pts[3 + 3 * slot].x = 0.5;
            seventytwochain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * seventytwochain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&seventytwochain_pts);
    var seventytwochain_arcs: [144]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 72) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            seventytwochain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            seventytwochain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var seventytwochain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var seventytwochain_count: u32 = 0;
    const seventytwochain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &seventytwochain_arcs,
        144,
        &seventytwochain_regions,
        &seventytwochain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, seventytwochain_st);
    try testing.expectEqual(@as(u32, 72), seventytwochain_count);
    try testing.expect(seventytwochain_regions != null);
    if (seventytwochain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var seventytwochain_slot: u32 = 0;
        while (seventytwochain_slot < 72) : (seventytwochain_slot += 1) {
            try testing.expect(@abs(r[seventytwochain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(seventytwochain_regions);
    }

    var seventythreechain_pts: [220]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < seventythreechain_pts.len) : (slot += 1) {
            seventythreechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const seventythreechain_s3 = @sqrt(3.0);
    seventythreechain_pts[1].x = 1;
    seventythreechain_pts[2].x = 0.5;
    seventythreechain_pts[2].y = seventythreechain_s3 / 2.0;
    seventythreechain_pts[3].x = 0.5;
    seventythreechain_pts[3].y = -seventythreechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 73) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * seventythreechain_s3;
            seventythreechain_pts[1 + 3 * slot].y = y;
            seventythreechain_pts[2 + 3 * slot].x = 1;
            seventythreechain_pts[2 + 3 * slot].y = y;
            seventythreechain_pts[3 + 3 * slot].x = 0.5;
            seventythreechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * seventythreechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&seventythreechain_pts);
    var seventythreechain_arcs: [146]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 73) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            seventythreechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            seventythreechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var seventythreechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var seventythreechain_count: u32 = 0;
    const seventythreechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &seventythreechain_arcs,
        146,
        &seventythreechain_regions,
        &seventythreechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, seventythreechain_st);
    try testing.expectEqual(@as(u32, 73), seventythreechain_count);
    try testing.expect(seventythreechain_regions != null);
    if (seventythreechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var seventythreechain_slot: u32 = 0;
        while (seventythreechain_slot < 73) : (seventythreechain_slot += 1) {
            try testing.expect(@abs(r[seventythreechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(seventythreechain_regions);
    }

    var seventyfourchain_pts: [223]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < seventyfourchain_pts.len) : (slot += 1) {
            seventyfourchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const seventyfourchain_s3 = @sqrt(3.0);
    seventyfourchain_pts[1].x = 1;
    seventyfourchain_pts[2].x = 0.5;
    seventyfourchain_pts[2].y = seventyfourchain_s3 / 2.0;
    seventyfourchain_pts[3].x = 0.5;
    seventyfourchain_pts[3].y = -seventyfourchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 74) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * seventyfourchain_s3;
            seventyfourchain_pts[1 + 3 * slot].y = y;
            seventyfourchain_pts[2 + 3 * slot].x = 1;
            seventyfourchain_pts[2 + 3 * slot].y = y;
            seventyfourchain_pts[3 + 3 * slot].x = 0.5;
            seventyfourchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * seventyfourchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&seventyfourchain_pts);
    var seventyfourchain_arcs: [148]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 74) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            seventyfourchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            seventyfourchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var seventyfourchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var seventyfourchain_count: u32 = 0;
    const seventyfourchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &seventyfourchain_arcs,
        148,
        &seventyfourchain_regions,
        &seventyfourchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, seventyfourchain_st);
    try testing.expectEqual(@as(u32, 74), seventyfourchain_count);
    try testing.expect(seventyfourchain_regions != null);
    if (seventyfourchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var seventyfourchain_slot: u32 = 0;
        while (seventyfourchain_slot < 74) : (seventyfourchain_slot += 1) {
            try testing.expect(@abs(r[seventyfourchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(seventyfourchain_regions);
    }

    var seventyfivechain_pts: [226]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < seventyfivechain_pts.len) : (slot += 1) {
            seventyfivechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const seventyfivechain_s3 = @sqrt(3.0);
    seventyfivechain_pts[1].x = 1;
    seventyfivechain_pts[2].x = 0.5;
    seventyfivechain_pts[2].y = seventyfivechain_s3 / 2.0;
    seventyfivechain_pts[3].x = 0.5;
    seventyfivechain_pts[3].y = -seventyfivechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 75) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * seventyfivechain_s3;
            seventyfivechain_pts[1 + 3 * slot].y = y;
            seventyfivechain_pts[2 + 3 * slot].x = 1;
            seventyfivechain_pts[2 + 3 * slot].y = y;
            seventyfivechain_pts[3 + 3 * slot].x = 0.5;
            seventyfivechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * seventyfivechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&seventyfivechain_pts);
    var seventyfivechain_arcs: [150]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 75) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            seventyfivechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            seventyfivechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var seventyfivechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var seventyfivechain_count: u32 = 0;
    const seventyfivechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &seventyfivechain_arcs,
        150,
        &seventyfivechain_regions,
        &seventyfivechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, seventyfivechain_st);
    try testing.expectEqual(@as(u32, 75), seventyfivechain_count);
    try testing.expect(seventyfivechain_regions != null);
    if (seventyfivechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var seventyfivechain_slot: u32 = 0;
        while (seventyfivechain_slot < 75) : (seventyfivechain_slot += 1) {
            try testing.expect(@abs(r[seventyfivechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(seventyfivechain_regions);
    }

    var seventysixchain_pts: [229]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < seventysixchain_pts.len) : (slot += 1) {
            seventysixchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const seventysixchain_s3 = @sqrt(3.0);
    seventysixchain_pts[1].x = 1;
    seventysixchain_pts[2].x = 0.5;
    seventysixchain_pts[2].y = seventysixchain_s3 / 2.0;
    seventysixchain_pts[3].x = 0.5;
    seventysixchain_pts[3].y = -seventysixchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 76) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * seventysixchain_s3;
            seventysixchain_pts[1 + 3 * slot].y = y;
            seventysixchain_pts[2 + 3 * slot].x = 1;
            seventysixchain_pts[2 + 3 * slot].y = y;
            seventysixchain_pts[3 + 3 * slot].x = 0.5;
            seventysixchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * seventysixchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&seventysixchain_pts);
    var seventysixchain_arcs: [152]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 76) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            seventysixchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            seventysixchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var seventysixchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var seventysixchain_count: u32 = 0;
    const seventysixchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &seventysixchain_arcs,
        152,
        &seventysixchain_regions,
        &seventysixchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, seventysixchain_st);
    try testing.expectEqual(@as(u32, 76), seventysixchain_count);
    try testing.expect(seventysixchain_regions != null);
    if (seventysixchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var seventysixchain_slot: u32 = 0;
        while (seventysixchain_slot < 76) : (seventysixchain_slot += 1) {
            try testing.expect(@abs(r[seventysixchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(seventysixchain_regions);
    }

    var seventysevenchain_pts: [232]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < seventysevenchain_pts.len) : (slot += 1) {
            seventysevenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const seventysevenchain_s3 = @sqrt(3.0);
    seventysevenchain_pts[1].x = 1;
    seventysevenchain_pts[2].x = 0.5;
    seventysevenchain_pts[2].y = seventysevenchain_s3 / 2.0;
    seventysevenchain_pts[3].x = 0.5;
    seventysevenchain_pts[3].y = -seventysevenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 77) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * seventysevenchain_s3;
            seventysevenchain_pts[1 + 3 * slot].y = y;
            seventysevenchain_pts[2 + 3 * slot].x = 1;
            seventysevenchain_pts[2 + 3 * slot].y = y;
            seventysevenchain_pts[3 + 3 * slot].x = 0.5;
            seventysevenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * seventysevenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&seventysevenchain_pts);
    var seventysevenchain_arcs: [154]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 77) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            seventysevenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            seventysevenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var seventysevenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var seventysevenchain_count: u32 = 0;
    const seventysevenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &seventysevenchain_arcs,
        154,
        &seventysevenchain_regions,
        &seventysevenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, seventysevenchain_st);
    try testing.expectEqual(@as(u32, 77), seventysevenchain_count);
    try testing.expect(seventysevenchain_regions != null);
    if (seventysevenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var seventysevenchain_slot: u32 = 0;
        while (seventysevenchain_slot < 77) : (seventysevenchain_slot += 1) {
            try testing.expect(@abs(r[seventysevenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(seventysevenchain_regions);
    }

    var seventyeightchain_pts: [235]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < seventyeightchain_pts.len) : (slot += 1) {
            seventyeightchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const seventyeightchain_s3 = @sqrt(3.0);
    seventyeightchain_pts[1].x = 1;
    seventyeightchain_pts[2].x = 0.5;
    seventyeightchain_pts[2].y = seventyeightchain_s3 / 2.0;
    seventyeightchain_pts[3].x = 0.5;
    seventyeightchain_pts[3].y = -seventyeightchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 78) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * seventyeightchain_s3;
            seventyeightchain_pts[1 + 3 * slot].y = y;
            seventyeightchain_pts[2 + 3 * slot].x = 1;
            seventyeightchain_pts[2 + 3 * slot].y = y;
            seventyeightchain_pts[3 + 3 * slot].x = 0.5;
            seventyeightchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * seventyeightchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&seventyeightchain_pts);
    var seventyeightchain_arcs: [156]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 78) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            seventyeightchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            seventyeightchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var seventyeightchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var seventyeightchain_count: u32 = 0;
    const seventyeightchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &seventyeightchain_arcs,
        156,
        &seventyeightchain_regions,
        &seventyeightchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, seventyeightchain_st);
    try testing.expectEqual(@as(u32, 78), seventyeightchain_count);
    try testing.expect(seventyeightchain_regions != null);
    if (seventyeightchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var seventyeightchain_slot: u32 = 0;
        while (seventyeightchain_slot < 78) : (seventyeightchain_slot += 1) {
            try testing.expect(@abs(r[seventyeightchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(seventyeightchain_regions);
    }

    var seventyninechain_pts: [238]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < seventyninechain_pts.len) : (slot += 1) {
            seventyninechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const seventyninechain_s3 = @sqrt(3.0);
    seventyninechain_pts[1].x = 1;
    seventyninechain_pts[2].x = 0.5;
    seventyninechain_pts[2].y = seventyninechain_s3 / 2.0;
    seventyninechain_pts[3].x = 0.5;
    seventyninechain_pts[3].y = -seventyninechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 79) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * seventyninechain_s3;
            seventyninechain_pts[1 + 3 * slot].y = y;
            seventyninechain_pts[2 + 3 * slot].x = 1;
            seventyninechain_pts[2 + 3 * slot].y = y;
            seventyninechain_pts[3 + 3 * slot].x = 0.5;
            seventyninechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * seventyninechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&seventyninechain_pts);
    var seventyninechain_arcs: [158]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 79) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            seventyninechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            seventyninechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var seventyninechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var seventyninechain_count: u32 = 0;
    const seventyninechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &seventyninechain_arcs,
        158,
        &seventyninechain_regions,
        &seventyninechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, seventyninechain_st);
    try testing.expectEqual(@as(u32, 79), seventyninechain_count);
    try testing.expect(seventyninechain_regions != null);
    if (seventyninechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var seventyninechain_slot: u32 = 0;
        while (seventyninechain_slot < 79) : (seventyninechain_slot += 1) {
            try testing.expect(@abs(r[seventyninechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(seventyninechain_regions);
    }

    var eightychain_pts: [241]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < eightychain_pts.len) : (slot += 1) {
            eightychain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const eightychain_s3 = @sqrt(3.0);
    eightychain_pts[1].x = 1;
    eightychain_pts[2].x = 0.5;
    eightychain_pts[2].y = eightychain_s3 / 2.0;
    eightychain_pts[3].x = 0.5;
    eightychain_pts[3].y = -eightychain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 80) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * eightychain_s3;
            eightychain_pts[1 + 3 * slot].y = y;
            eightychain_pts[2 + 3 * slot].x = 1;
            eightychain_pts[2 + 3 * slot].y = y;
            eightychain_pts[3 + 3 * slot].x = 0.5;
            eightychain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * eightychain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&eightychain_pts);
    var eightychain_arcs: [160]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 80) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            eightychain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            eightychain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var eightychain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightychain_count: u32 = 0;
    const eightychain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &eightychain_arcs,
        160,
        &eightychain_regions,
        &eightychain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightychain_st);
    try testing.expectEqual(@as(u32, 80), eightychain_count);
    try testing.expect(eightychain_regions != null);
    if (eightychain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eightychain_slot: u32 = 0;
        while (eightychain_slot < 80) : (eightychain_slot += 1) {
            try testing.expect(@abs(r[eightychain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(eightychain_regions);
    }

    var eightyonechain_pts: [244]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < eightyonechain_pts.len) : (slot += 1) {
            eightyonechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const eightyonechain_s3 = @sqrt(3.0);
    eightyonechain_pts[1].x = 1;
    eightyonechain_pts[2].x = 0.5;
    eightyonechain_pts[2].y = eightyonechain_s3 / 2.0;
    eightyonechain_pts[3].x = 0.5;
    eightyonechain_pts[3].y = -eightyonechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 81) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * eightyonechain_s3;
            eightyonechain_pts[1 + 3 * slot].y = y;
            eightyonechain_pts[2 + 3 * slot].x = 1;
            eightyonechain_pts[2 + 3 * slot].y = y;
            eightyonechain_pts[3 + 3 * slot].x = 0.5;
            eightyonechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * eightyonechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&eightyonechain_pts);
    var eightyonechain_arcs: [162]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 81) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            eightyonechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            eightyonechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var eightyonechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightyonechain_count: u32 = 0;
    const eightyonechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &eightyonechain_arcs,
        162,
        &eightyonechain_regions,
        &eightyonechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightyonechain_st);
    try testing.expectEqual(@as(u32, 81), eightyonechain_count);
    try testing.expect(eightyonechain_regions != null);
    if (eightyonechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eightyonechain_slot: u32 = 0;
        while (eightyonechain_slot < 81) : (eightyonechain_slot += 1) {
            try testing.expect(@abs(r[eightyonechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(eightyonechain_regions);
    }

    var eightytwochain_pts: [247]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < eightytwochain_pts.len) : (slot += 1) {
            eightytwochain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const eightytwochain_s3 = @sqrt(3.0);
    eightytwochain_pts[1].x = 1;
    eightytwochain_pts[2].x = 0.5;
    eightytwochain_pts[2].y = eightytwochain_s3 / 2.0;
    eightytwochain_pts[3].x = 0.5;
    eightytwochain_pts[3].y = -eightytwochain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 82) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * eightytwochain_s3;
            eightytwochain_pts[1 + 3 * slot].y = y;
            eightytwochain_pts[2 + 3 * slot].x = 1;
            eightytwochain_pts[2 + 3 * slot].y = y;
            eightytwochain_pts[3 + 3 * slot].x = 0.5;
            eightytwochain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * eightytwochain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&eightytwochain_pts);
    var eightytwochain_arcs: [164]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 82) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            eightytwochain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            eightytwochain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var eightytwochain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightytwochain_count: u32 = 0;
    const eightytwochain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &eightytwochain_arcs,
        164,
        &eightytwochain_regions,
        &eightytwochain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightytwochain_st);
    try testing.expectEqual(@as(u32, 82), eightytwochain_count);
    try testing.expect(eightytwochain_regions != null);
    if (eightytwochain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eightytwochain_slot: u32 = 0;
        while (eightytwochain_slot < 82) : (eightytwochain_slot += 1) {
            try testing.expect(@abs(r[eightytwochain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(eightytwochain_regions);
    }

    var eightythreechain_pts: [250]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < eightythreechain_pts.len) : (slot += 1) {
            eightythreechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const eightythreechain_s3 = @sqrt(3.0);
    eightythreechain_pts[1].x = 1;
    eightythreechain_pts[2].x = 0.5;
    eightythreechain_pts[2].y = eightythreechain_s3 / 2.0;
    eightythreechain_pts[3].x = 0.5;
    eightythreechain_pts[3].y = -eightythreechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 83) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * eightythreechain_s3;
            eightythreechain_pts[1 + 3 * slot].y = y;
            eightythreechain_pts[2 + 3 * slot].x = 1;
            eightythreechain_pts[2 + 3 * slot].y = y;
            eightythreechain_pts[3 + 3 * slot].x = 0.5;
            eightythreechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * eightythreechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&eightythreechain_pts);
    var eightythreechain_arcs: [166]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 83) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            eightythreechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            eightythreechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var eightythreechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightythreechain_count: u32 = 0;
    const eightythreechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &eightythreechain_arcs,
        166,
        &eightythreechain_regions,
        &eightythreechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightythreechain_st);
    try testing.expectEqual(@as(u32, 83), eightythreechain_count);
    try testing.expect(eightythreechain_regions != null);
    if (eightythreechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eightythreechain_slot: u32 = 0;
        while (eightythreechain_slot < 83) : (eightythreechain_slot += 1) {
            try testing.expect(@abs(r[eightythreechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(eightythreechain_regions);
    }

    var eightyfourchain_pts: [253]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < eightyfourchain_pts.len) : (slot += 1) {
            eightyfourchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const eightyfourchain_s3 = @sqrt(3.0);
    eightyfourchain_pts[1].x = 1;
    eightyfourchain_pts[2].x = 0.5;
    eightyfourchain_pts[2].y = eightyfourchain_s3 / 2.0;
    eightyfourchain_pts[3].x = 0.5;
    eightyfourchain_pts[3].y = -eightyfourchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 84) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * eightyfourchain_s3;
            eightyfourchain_pts[1 + 3 * slot].y = y;
            eightyfourchain_pts[2 + 3 * slot].x = 1;
            eightyfourchain_pts[2 + 3 * slot].y = y;
            eightyfourchain_pts[3 + 3 * slot].x = 0.5;
            eightyfourchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * eightyfourchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&eightyfourchain_pts);
    var eightyfourchain_arcs: [168]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 84) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            eightyfourchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            eightyfourchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var eightyfourchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightyfourchain_count: u32 = 0;
    const eightyfourchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &eightyfourchain_arcs,
        168,
        &eightyfourchain_regions,
        &eightyfourchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightyfourchain_st);
    try testing.expectEqual(@as(u32, 84), eightyfourchain_count);
    try testing.expect(eightyfourchain_regions != null);
    if (eightyfourchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eightyfourchain_slot: u32 = 0;
        while (eightyfourchain_slot < 84) : (eightyfourchain_slot += 1) {
            try testing.expect(@abs(r[eightyfourchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(eightyfourchain_regions);
    }

    var eightyfivechain_pts: [256]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < eightyfivechain_pts.len) : (slot += 1) {
            eightyfivechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const eightyfivechain_s3 = @sqrt(3.0);
    eightyfivechain_pts[1].x = 1;
    eightyfivechain_pts[2].x = 0.5;
    eightyfivechain_pts[2].y = eightyfivechain_s3 / 2.0;
    eightyfivechain_pts[3].x = 0.5;
    eightyfivechain_pts[3].y = -eightyfivechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 85) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * eightyfivechain_s3;
            eightyfivechain_pts[1 + 3 * slot].y = y;
            eightyfivechain_pts[2 + 3 * slot].x = 1;
            eightyfivechain_pts[2 + 3 * slot].y = y;
            eightyfivechain_pts[3 + 3 * slot].x = 0.5;
            eightyfivechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * eightyfivechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&eightyfivechain_pts);
    var eightyfivechain_arcs: [170]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 85) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            eightyfivechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            eightyfivechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var eightyfivechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightyfivechain_count: u32 = 0;
    const eightyfivechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &eightyfivechain_arcs,
        170,
        &eightyfivechain_regions,
        &eightyfivechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightyfivechain_st);
    try testing.expectEqual(@as(u32, 85), eightyfivechain_count);
    try testing.expect(eightyfivechain_regions != null);
    if (eightyfivechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eightyfivechain_slot: u32 = 0;
        while (eightyfivechain_slot < 85) : (eightyfivechain_slot += 1) {
            try testing.expect(@abs(r[eightyfivechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(eightyfivechain_regions);
    }

    var eightysixchain_pts: [259]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < eightysixchain_pts.len) : (slot += 1) {
            eightysixchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const eightysixchain_s3 = @sqrt(3.0);
    eightysixchain_pts[1].x = 1;
    eightysixchain_pts[2].x = 0.5;
    eightysixchain_pts[2].y = eightysixchain_s3 / 2.0;
    eightysixchain_pts[3].x = 0.5;
    eightysixchain_pts[3].y = -eightysixchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 86) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * eightysixchain_s3;
            eightysixchain_pts[1 + 3 * slot].y = y;
            eightysixchain_pts[2 + 3 * slot].x = 1;
            eightysixchain_pts[2 + 3 * slot].y = y;
            eightysixchain_pts[3 + 3 * slot].x = 0.5;
            eightysixchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * eightysixchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&eightysixchain_pts);
    var eightysixchain_arcs: [172]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 86) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            eightysixchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            eightysixchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var eightysixchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightysixchain_count: u32 = 0;
    const eightysixchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &eightysixchain_arcs,
        172,
        &eightysixchain_regions,
        &eightysixchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightysixchain_st);
    try testing.expectEqual(@as(u32, 86), eightysixchain_count);
    try testing.expect(eightysixchain_regions != null);
    if (eightysixchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eightysixchain_slot: u32 = 0;
        while (eightysixchain_slot < 86) : (eightysixchain_slot += 1) {
            try testing.expect(@abs(r[eightysixchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(eightysixchain_regions);
    }

    var eightysevenchain_pts: [262]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < eightysevenchain_pts.len) : (slot += 1) {
            eightysevenchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const eightysevenchain_s3 = @sqrt(3.0);
    eightysevenchain_pts[1].x = 1;
    eightysevenchain_pts[2].x = 0.5;
    eightysevenchain_pts[2].y = eightysevenchain_s3 / 2.0;
    eightysevenchain_pts[3].x = 0.5;
    eightysevenchain_pts[3].y = -eightysevenchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 87) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * eightysevenchain_s3;
            eightysevenchain_pts[1 + 3 * slot].y = y;
            eightysevenchain_pts[2 + 3 * slot].x = 1;
            eightysevenchain_pts[2 + 3 * slot].y = y;
            eightysevenchain_pts[3 + 3 * slot].x = 0.5;
            eightysevenchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * eightysevenchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&eightysevenchain_pts);
    var eightysevenchain_arcs: [174]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 87) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            eightysevenchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            eightysevenchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var eightysevenchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightysevenchain_count: u32 = 0;
    const eightysevenchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &eightysevenchain_arcs,
        174,
        &eightysevenchain_regions,
        &eightysevenchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightysevenchain_st);
    try testing.expectEqual(@as(u32, 87), eightysevenchain_count);
    try testing.expect(eightysevenchain_regions != null);
    if (eightysevenchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eightysevenchain_slot: u32 = 0;
        while (eightysevenchain_slot < 87) : (eightysevenchain_slot += 1) {
            try testing.expect(@abs(r[eightysevenchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(eightysevenchain_regions);
    }

    var eightyeightchain_pts: [265]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < eightyeightchain_pts.len) : (slot += 1) {
            eightyeightchain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const eightyeightchain_s3 = @sqrt(3.0);
    eightyeightchain_pts[1].x = 1;
    eightyeightchain_pts[2].x = 0.5;
    eightyeightchain_pts[2].y = eightyeightchain_s3 / 2.0;
    eightyeightchain_pts[3].x = 0.5;
    eightyeightchain_pts[3].y = -eightyeightchain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 88) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * eightyeightchain_s3;
            eightyeightchain_pts[1 + 3 * slot].y = y;
            eightyeightchain_pts[2 + 3 * slot].x = 1;
            eightyeightchain_pts[2 + 3 * slot].y = y;
            eightyeightchain_pts[3 + 3 * slot].x = 0.5;
            eightyeightchain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * eightyeightchain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&eightyeightchain_pts);
    var eightyeightchain_arcs: [176]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 88) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            eightyeightchain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            eightyeightchain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var eightyeightchain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightyeightchain_count: u32 = 0;
    const eightyeightchain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &eightyeightchain_arcs,
        176,
        &eightyeightchain_regions,
        &eightyeightchain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightyeightchain_st);
    try testing.expectEqual(@as(u32, 88), eightyeightchain_count);
    try testing.expect(eightyeightchain_regions != null);
    if (eightyeightchain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eightyeightchain_slot: u32 = 0;
        while (eightyeightchain_slot < 88) : (eightyeightchain_slot += 1) {
            try testing.expect(@abs(r[eightyeightchain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(eightyeightchain_regions);
    }

    var eightyninechain_pts: [268]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < eightyninechain_pts.len) : (slot += 1) {
            eightyninechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const eightyninechain_s3 = @sqrt(3.0);
    eightyninechain_pts[1].x = 1;
    eightyninechain_pts[2].x = 0.5;
    eightyninechain_pts[2].y = eightyninechain_s3 / 2.0;
    eightyninechain_pts[3].x = 0.5;
    eightyninechain_pts[3].y = -eightyninechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 89) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * eightyninechain_s3;
            eightyninechain_pts[1 + 3 * slot].y = y;
            eightyninechain_pts[2 + 3 * slot].x = 1;
            eightyninechain_pts[2 + 3 * slot].y = y;
            eightyninechain_pts[3 + 3 * slot].x = 0.5;
            eightyninechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * eightyninechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&eightyninechain_pts);
    var eightyninechain_arcs: [178]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 89) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            eightyninechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            eightyninechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var eightyninechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var eightyninechain_count: u32 = 0;
    const eightyninechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &eightyninechain_arcs,
        178,
        &eightyninechain_regions,
        &eightyninechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, eightyninechain_st);
    try testing.expectEqual(@as(u32, 89), eightyninechain_count);
    try testing.expect(eightyninechain_regions != null);
    if (eightyninechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var eightyninechain_slot: u32 = 0;
        while (eightyninechain_slot < 89) : (eightyninechain_slot += 1) {
            try testing.expect(@abs(r[eightyninechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(eightyninechain_regions);
    }

    var ninetychain_pts: [271]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < ninetychain_pts.len) : (slot += 1) {
            ninetychain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const ninetychain_s3 = @sqrt(3.0);
    ninetychain_pts[1].x = 1;
    ninetychain_pts[2].x = 0.5;
    ninetychain_pts[2].y = ninetychain_s3 / 2.0;
    ninetychain_pts[3].x = 0.5;
    ninetychain_pts[3].y = -ninetychain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 90) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * ninetychain_s3;
            ninetychain_pts[1 + 3 * slot].y = y;
            ninetychain_pts[2 + 3 * slot].x = 1;
            ninetychain_pts[2 + 3 * slot].y = y;
            ninetychain_pts[3 + 3 * slot].x = 0.5;
            ninetychain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * ninetychain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&ninetychain_pts);
    var ninetychain_arcs: [180]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 90) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            ninetychain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            ninetychain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var ninetychain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var ninetychain_count: u32 = 0;
    const ninetychain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &ninetychain_arcs,
        180,
        &ninetychain_regions,
        &ninetychain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, ninetychain_st);
    try testing.expectEqual(@as(u32, 90), ninetychain_count);
    try testing.expect(ninetychain_regions != null);
    if (ninetychain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var ninetychain_slot: u32 = 0;
        while (ninetychain_slot < 90) : (ninetychain_slot += 1) {
            try testing.expect(@abs(r[ninetychain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(ninetychain_regions);
    }

    var ninetyonechain_pts: [274]cad.c_abi.CadSketchPoint2D = undefined;
    {
        var slot: usize = 0;
        while (slot < ninetyonechain_pts.len) : (slot += 1) {
            ninetyonechain_pts[slot] = .{
                .id = @intCast(slot + 1),
                .x = 0,
                .y = 0,
                .is_fixed = 0,
                .is_construction = 0,
            };
        }
    }
    const ninetyonechain_s3 = @sqrt(3.0);
    ninetyonechain_pts[1].x = 1;
    ninetyonechain_pts[2].x = 0.5;
    ninetyonechain_pts[2].y = ninetyonechain_s3 / 2.0;
    ninetyonechain_pts[3].x = 0.5;
    ninetyonechain_pts[3].y = -ninetyonechain_s3 / 2.0;
    {
        var slot: usize = 1;
        while (slot < 91) : (slot += 1) {
            const y = @as(f64, @floatFromInt(slot)) * ninetyonechain_s3;
            ninetyonechain_pts[1 + 3 * slot].y = y;
            ninetyonechain_pts[2 + 3 * slot].x = 1;
            ninetyonechain_pts[2 + 3 * slot].y = y;
            ninetyonechain_pts[3 + 3 * slot].x = 0.5;
            ninetyonechain_pts[3 + 3 * slot].y = (2.0 * @as(f64, @floatFromInt(slot)) + 1.0) * ninetyonechain_s3 / 2.0;
        }
    }
    cad.sketch2d.bindRegionPoints(&ninetyonechain_pts);
    var ninetyonechain_arcs: [182]cad.c_abi.CadSketchArc2D = undefined;
    {
        var slot: usize = 0;
        while (slot < 91) : (slot += 1) {
            const start_id: u32 = if (slot <= 1) 3 else @intCast(3 * slot + 1);
            const end_id: u32 = if (slot == 0) 4 else @intCast(4 + 3 * slot);
            const left_id: u32 = if (slot == 0) 1 else @intCast(2 + 3 * slot);
            const right_id: u32 = if (slot == 0) 2 else @intCast(3 + 3 * slot);
            ninetyonechain_arcs[slot * 2] = .{
                .id = @intCast(slot * 2 + 1),
                .center_point_id = left_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
            ninetyonechain_arcs[slot * 2 + 1] = .{
                .id = @intCast(slot * 2 + 2),
                .center_point_id = right_id,
                .start_point_id = start_id,
                .end_point_id = end_id,
                .radius = 1,
                .is_construction = 0,
            };
        }
    }
    var ninetyonechain_regions: ?[*]cad.c_abi.CadSketchRegion = null;
    var ninetyonechain_count: u32 = 0;
    const ninetyonechain_st = cad.cad_sketch_extract_regions(
        null,
        0,
        &ninetyonechain_arcs,
        182,
        &ninetyonechain_regions,
        &ninetyonechain_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, ninetyonechain_st);
    try testing.expectEqual(@as(u32, 91), ninetyonechain_count);
    try testing.expect(ninetyonechain_regions != null);
    if (ninetyonechain_regions) |r| {
        const lens_area = 2.0 * std.math.pi / 3.0 - @sqrt(3.0) / 2.0;
        var ninetyonechain_slot: u32 = 0;
        while (ninetyonechain_slot < 91) : (ninetyonechain_slot += 1) {
            try testing.expect(@abs(r[ninetyonechain_slot].area - lens_area) < 1e-8);
        }
        cad.cad_sketch_regions_free(ninetyonechain_regions);
    }
}

test "Wave 13: 3D Sketch Solver" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();

    var pts = [_]cad.c_abi.CadSketchPoint3D{
        .{ .id = 1, .x = 0, .y = 0, .z = 0, .is_fixed = 1, .is_construction = 0 },
        .{ .id = 2, .x = 5, .y = 3, .z = 2, .is_fixed = 0, .is_construction = 0 },
    };
    const cns = [_]cad.c_abi.CadSketchConstraint3D{
        .{
            .id = 10,
            .type = .AlongX,
            .entity1_id = 1,
            .entity2_id = 2,
            .parameter_value = 0,
            .plane_normal = [_]f64{ 0, 0, 0 },
            .is_driving = 1,
        },
        .{
            .id = 11,
            .type = .Distance,
            .entity1_id = 1,
            .entity2_id = 2,
            .parameter_value = 10.0,
            .plane_normal = [_]f64{ 0, 0, 0 },
            .is_driving = 1,
        },
    };

    var status: cad.c_abi.CadSolverStatus = undefined;
    const st = cad.cad_sketch3d_solve(
        &pts,
        2,
        null,
        0,
        null,
        0,
        null,
        0,
        &cns,
        2,
        50,
        1e-6,
        &status,
    );
    try testing.expectEqual(cad.CadStatus.Ok, st);
    try testing.expectEqual(cad.c_abi.CadSolveState.UnderConstrained, status.solve_state);
    try testing.expectApproxEqAbs(@as(f64, 10.0), pts[1].x, 1e-4);
    try testing.expectApproxEqAbs(@as(f64, 0.0), pts[1].y, 1e-4);
    try testing.expectApproxEqAbs(@as(f64, 0.0), pts[1].z, 1e-4);

    var dof: u32 = 0;
    const dof_st = cad.cad_sketch3d_get_dof(2, null, 0, null, 0, null, 0, &cns, 2, &dof);
    try testing.expectEqual(cad.CadStatus.Ok, dof_st);
    try testing.expectEqual(@as(u32, 3), dof); // AlongX removes 2, Distance removes 1
}

test "Wave 13: Assembly Kinematics & Exploded Views" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();

    var instances = [_]cad.c_abi.CadAssemblyInstance{
        .{
            .instance_id = 1,
            .solid_handle = 10,
            .is_grounded = 1,
            .initial_transform = [_]f32{
                1, 0, 0, 0,
                0, 1, 0, 0,
                0, 0, 1, 0,
                0, 0, 0, 1,
            },
            .name = std.mem.zeroes([32]u8),
        },
        .{
            .instance_id = 2,
            .solid_handle = 11,
            .is_grounded = 0,
            .initial_transform = [_]f32{
                1, 0, 0, 0,
                0, 1, 0, 0,
                0, 0, 1, 0,
                10, 0, 0, 1,
            },
            .name = std.mem.zeroes([32]u8),
        },
    };

    const mates = [_]cad.c_abi.CadAssemblyMate{
        .{
            .mate_id = 1,
            .type = .RackPinion,
            .instance1_id = 1,
            .entity1_topo_id = .{ .raw = 0 },
            .instance2_id = 2,
            .entity2_topo_id = .{ .raw = 0 },
            .is_anti_aligned = 0,
            .parameter_value = 5.0,
            .limits_min = -100.0,
            .limits_max = 100.0,
        },
    };

    var xforms: [32]f32 = undefined;
    var status: cad.c_abi.CadAssemblySolveStatus = undefined;

    const step_st = cad.cad_assembly_step_motion(
        &instances,
        2,
        &mates,
        1,
        0.1,
        &xforms,
        &status,
    );
    try testing.expectEqual(cad.CadStatus.Ok, step_st);
    try testing.expectEqual(cad.c_abi.CadSolveState.Solved, status.solve_state);

    var trails: [2]cad.c_abi.CadExplodeTrailLine = undefined;
    var trail_count: u32 = 0;
    const exp_st = cad.cad_assembly_exploded_view(
        &instances,
        2,
        1.5,
        &xforms,
        &trails,
        &trail_count,
    );
    try testing.expectEqual(cad.CadStatus.Ok, exp_st);
    try testing.expectEqual(@as(u32, 1), trail_count);
}

test "Wave 13: Datums, Hole Wizard, Threads, and Split Body" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();

    var dplane: cad.c_abi.CadDatumPlane = undefined;
    const dp_st = cad.cad_datum_plane(
        .Offset,
        &[_]f64{ 0, 0, 0 },
        &[_]f64{ 0, 0, 1 },
        25.0,
        0.0,
        &dplane,
    );
    try testing.expectEqual(cad.CadStatus.Ok, dp_st);
    try testing.expectApproxEqAbs(@as(f64, 25.0), dplane.offset_distance, 1e-4);

    var daxis: cad.c_abi.CadDatumAxis = undefined;
    const da_st = cad.cad_datum_axis(
        .Cylinder,
        &[_]f64{ 0, 0, 0 },
        &[_]f64{ 0, 1, 0 },
        &daxis,
    );
    try testing.expectEqual(cad.CadStatus.Ok, da_st);
    try testing.expectApproxEqAbs(@as(f64, 1.0), daxis.direction.y, 1e-4);

    var solid_pos: cad.c_abi.CadSolidHandle = 0;
    var solid_neg: cad.c_abi.CadSolidHandle = 0;
    const sb_st = cad.cad_op_split_body(
        1,
        &[_]f64{ 0, 0, 5 },
        &[_]f64{ 0, 0, 1 },
        &solid_pos,
        &solid_neg,
    );
    try testing.expectEqual(cad.CadStatus.InvalidArguments, sb_st);
    try testing.expectEqual(@as(cad.c_abi.CadSolidHandle, 0), solid_pos);
    try testing.expectEqual(@as(cad.c_abi.CadSolidHandle, 0), solid_neg);
}
