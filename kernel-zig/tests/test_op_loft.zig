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

fn square(size: f64) [4]cad.c_abi.CadWireSegment2D {
    return .{
        line(.{ 0, 0 }, .{ size, 0 }),
        line(.{ size, 0 }, .{ size, size }),
        line(.{ size, size }, .{ 0, size }),
        line(.{ 0, size }, .{ 0, 0 }),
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

test "loft joins the section wires" {
    var bottom = square(10);
    var top = square(10);
    const bottom_wire = cad.c_abi.CadWire2D{ .segments = &bottom, .segment_count = 4, .is_closed = true };
    const top_wire = cad.c_abi.CadWire2D{ .segments = &top, .segment_count = 4, .is_closed = true };
    const same = [_]? *const cad.c_abi.CadWire2D{ &bottom_wire, &top_wire };
    var solid: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_loft_wires(&same, 2, 0, &solid));
    defer _ = cad.cad_solid_release(solid);

    // The stub is a 2×2×3 box and has no lofted mesh.
    const mesh = cad.tess_export.getSolidMesh(solid);
    try testing.expect(mesh != null);
    const volume = mesh.?.computeEnclosedVolume();
    try testing.expect(volume > 90 and volume < 110);
    try testing.expect(axisSpan(solid, 0) > 8);
    try testing.expectApproxEqAbs(@as(f64, 1), axisSpan(solid, 2), 1e-6);

    var small = square(2);
    const small_wire = cad.c_abi.CadWire2D{ .segments = &small, .segment_count = 4, .is_closed = true };
    const tapered = [_]? *const cad.c_abi.CadWire2D{ &bottom_wire, &small_wire };
    var frustum: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_loft_wires(&tapered, 2, 0, &frustum));
    defer _ = cad.cad_solid_release(frustum);
    const tapered_volume = cad.tess_export.getSolidMesh(frustum).?.computeEnclosedVolume();
    try testing.expect(tapered_volume > 35 and tapered_volume < 48);
    try testing.expect(axisSpan(frustum, 0) > 8);
}

fn midWider(handle: u64) bool {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    for (mesh.vertices.items) |p| {
        if (p.z > 0.4 and p.z < 0.6 and p.x > 2.2) return true;
    }
    return false;
}

fn hasMidVertex(handle: u64) bool {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    for (mesh.vertices.items) |p| {
        if (p.z > 0.2 and p.z < 0.8) return true;
    }
    return false;
}

test "loft continuity inserts a wider mid ring" {
    var bottom = square(2);
    var top = square(2);
    const bottom_wire = cad.c_abi.CadWire2D{ .segments = &bottom, .segment_count = 4, .is_closed = true };
    const top_wire = cad.c_abi.CadWire2D{ .segments = &top, .segment_count = 4, .is_closed = true };
    const pair = [_]? *const cad.c_abi.CadWire2D{ &bottom_wire, &top_wire };

    var ruled: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_loft_wires(&pair, 2, 0, &ruled));
    defer _ = cad.cad_solid_release(ruled);
    try testing.expect(!hasMidVertex(ruled));

    var bulged: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_loft_wires(&pair, 2, 1, &bulged));
    defer _ = cad.cad_solid_release(bulged);
    try testing.expect(midWider(bulged));
}

fn maxMidX(handle: u64) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var best: f64 = -1e300;
    for (mesh.vertices.items) |p| {
        if (p.z > 0.4 and p.z < 0.6) best = @max(best, p.x);
    }
    return best;
}

test "loft continuity 2 bulges farther than continuity 1" {
    var bottom = square(2);
    var top = square(2);
    const bottom_wire = cad.c_abi.CadWire2D{ .segments = &bottom, .segment_count = 4, .is_closed = true };
    const top_wire = cad.c_abi.CadWire2D{ .segments = &top, .segment_count = 4, .is_closed = true };
    const pair = [_]? *const cad.c_abi.CadWire2D{ &bottom_wire, &top_wire };

    var mild: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_loft_wires(&pair, 2, 1, &mild));
    defer _ = cad.cad_solid_release(mild);
    var strong: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_loft_wires(&pair, 2, 2, &strong));
    defer _ = cad.cad_solid_release(strong);
    try testing.expect(maxMidX(mild) < 2.6);
    try testing.expect(maxMidX(strong) > 2.8);
}

test "loft rejects a single section" {
    var only = square(10);
    const wire = cad.c_abi.CadWire2D{ .segments = &only, .segment_count = 4, .is_closed = true };
    const one = [_]? *const cad.c_abi.CadWire2D{&wire};
    var solid: u64 = 1;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_op_loft_wires(&one, 1, 0, &solid));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_op_loft_wires(null, 2, 0, &solid));
}
