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

fn tubeProfile() [4]cad.c_abi.CadWireSegment2D {
    return .{
        line(.{ 2, 0 }, .{ 4, 0 }),
        line(.{ 4, 0 }, .{ 4, 6 }),
        line(.{ 4, 6 }, .{ 2, 6 }),
        line(.{ 2, 6 }, .{ 2, 0 }),
    };
}

const Span = struct { lo: f64, hi: f64 };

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

test "revolve sweeps the profile around the axis" {
    var segs = tubeProfile();
    const wire = cad.c_abi.CadWire2D{ .segments = &segs, .segment_count = 4, .is_closed = true };
    const origin = [3]f64{ 0, 0, 10 };
    const up = [3]f64{ 0, 0, 1 };
    var solid: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_revolve_wire(&wire, &origin, &up, std.math.tau, &solid));
    defer _ = cad.cad_solid_release(solid);

    // The stub is a radius-1.5, height-3 cylinder and has no revolved mesh.
    const mesh = cad.tess_export.getSolidMesh(solid);
    try testing.expect(mesh != null);
    const volume = mesh.?.computeEnclosedVolume();
    try testing.expect(volume > 200 and volume < 250);
    const z = axisSpan(solid, 2);
    try testing.expect(z.lo > 9);
    try testing.expectApproxEqAbs(@as(f64, 6), z.hi - z.lo, 1e-6);
    var radial: f64 = 0;
    for (mesh.?.vertices.items) |p| {
        radial = @max(radial, @sqrt(p.x * p.x + p.y * p.y));
    }
    try testing.expect(radial > 3.5 and radial < 4.2);

    const side = [3]f64{ 1, 0, 0 };
    const at = [3]f64{ 0, 0, 0 };
    var along_x: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_revolve_wire(&wire, &at, &side, std.math.tau, &along_x));
    defer _ = cad.cad_solid_release(along_x);
    const x = axisSpan(along_x, 0);
    const y = axisSpan(along_x, 1);
    try testing.expectApproxEqAbs(@as(f64, 6), x.hi - x.lo, 1e-6);
    try testing.expect(y.hi - y.lo > 7);
}

fn annulus() [4]cad.c_abi.CadWireSegment2D {
    return .{
        line(.{ 5, -2 }, .{ 8, -2 }),
        line(.{ 8, -2 }, .{ 8, 2 }),
        line(.{ 8, 2 }, .{ 5, 2 }),
        line(.{ 5, 2 }, .{ 5, -2 }),
    };
}

fn onPlaneCount(handle: u64) usize {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var count: usize = 0;
    var t: usize = 0;
    while (t + 2 < mesh.indices.items.len) : (t += 3) {
        const a = mesh.vertices.items[mesh.indices.items[t]];
        const b = mesh.vertices.items[mesh.indices.items[t + 1]];
        const c = mesh.vertices.items[mesh.indices.items[t + 2]];
        if (@abs(a.x) < 0.05 and @abs(b.x) < 0.05 and @abs(c.x) < 0.05) count += 1;
    }
    return count;
}

test "revolve caps a partial turn" {
    var segs = annulus();
    const wire = cad.c_abi.CadWire2D{ .segments = &segs, .segment_count = 4, .is_closed = true };
    const origin = [3]f64{ 0, 0, 0 };
    const up = [3]f64{ 0, 0, 1 };

    var half: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_revolve_wire(&wire, &origin, &up, std.math.pi, &half));
    defer _ = cad.cad_solid_release(half);
    try testing.expect(onPlaneCount(half) > 0);

    var full: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_revolve_wire(&wire, &origin, &up, std.math.tau, &full));
    defer _ = cad.cad_solid_release(full);
    try testing.expectEqual(@as(usize, 0), onPlaneCount(full));
}

test "revolve rejects a zero axis" {
    var segs = tubeProfile();
    const wire = cad.c_abi.CadWire2D{ .segments = &segs, .segment_count = 4, .is_closed = true };
    const origin = [3]f64{ 0, 0, 0 };
    const zero = [3]f64{ 0, 0, 0 };
    var solid: u64 = 1;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_op_revolve_wire(&wire, &origin, &zero, std.math.tau, &solid));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_op_revolve_wire(null, &origin, &upAxis(), 1, &solid));
}

fn upAxis() [3]f64 {
    return .{ 0, 0, 1 };
}
