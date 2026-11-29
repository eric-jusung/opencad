const std = @import("std");
const c_abi = @import("../c_abi.zig");
const Vec2 = @import("../geom/vec2.zig").Vec2;

pub const CadSketchPoint2D = c_abi.CadSketchPoint2D;
pub const CadSketchLine2D = c_abi.CadSketchLine2D;
pub const CadSketchArc2D = c_abi.CadSketchArc2D;
pub const CadSketchCircle2D = c_abi.CadSketchCircle2D;
pub const CadSketchSpline2D = c_abi.CadSketchSpline2D;
pub const CadSketchEllipse2D = c_abi.CadSketchEllipse2D;
pub const CadSketchSlot2D = c_abi.CadSketchSlot2D;
pub const CadSketchPolygon2D = c_abi.CadSketchPolygon2D;
pub const CadSketchText2D = c_abi.CadSketchText2D;
pub const CadSketchBoolOp = c_abi.CadSketchBoolOp;
pub const CadSketchRegion = c_abi.CadSketchRegion;

/// Calculate intersection point between two infinite 2D lines
pub fn lineLineIntersect(p1: Vec2, p2: Vec2, p3: Vec2, p4: Vec2) ?Vec2 {
    const d = (p1.x - p2.x) * (p3.y - p4.y) - (p1.y - p2.y) * (p3.x - p4.x);
    if (@abs(d) < 1e-12) return null; // parallel

    const t = ((p1.x - p3.x) * (p3.y - p4.y) - (p1.y - p3.y) * (p3.x - p4.x)) / d;
    return Vec2.init(p1.x + t * (p2.x - p1.x), p1.y + t * (p2.y - p1.y));
}

/// Compute Shoelace formula polygon area
pub fn computePolygonArea(pts: []const [2]f64) f64 {
    if (pts.len < 3) return 0.0;
    var area: f64 = 0.0;
    for (pts, 0..) |p1, i| {
        const p2 = pts[(i + 1) % pts.len];
        area += (p1[0] * p2[1]) - (p2[0] * p1[1]);
    }
    return 0.5 * area;
}

/// Compute polygon perimeter
pub fn computePolygonPerimeter(pts: []const [2]f64) f64 {
    if (pts.len < 2) return 0.0;
    var perim: f64 = 0.0;
    for (pts, 0..) |p1, i| {
        const p2 = pts[(i + 1) % pts.len];
        const dx = p2[0] - p1[0];
        const dy = p2[1] - p1[1];
        perim += @sqrt(dx * dx + dy * dy);
    }
    return perim;
}

/// Wave 13: 2D Corner Fillet modifier
pub fn fillet2D(
    points: []CadSketchPoint2D,
    lines: []CadSketchLine2D,
    line1_id: u32,
    line2_id: u32,
    radius: f64,
    out_arc: *CadSketchArc2D,
) !u32 {
    var l1: ?*CadSketchLine2D = null;
    var l2: ?*CadSketchLine2D = null;
    for (lines) |*l| {
        if (l.id == line1_id) l1 = l;
        if (l.id == line2_id) l2 = l;
    }
    const line1 = l1 orelse return error.LineNotFound;
    const line2 = l2 orelse return error.LineNotFound;

    // Locate points
    var p1_start: ?*CadSketchPoint2D = null;
    var p1_end: ?*CadSketchPoint2D = null;
    var p2_start: ?*CadSketchPoint2D = null;
    var p2_end: ?*CadSketchPoint2D = null;

    const live = if (points.len > 1) points[0 .. points.len - 2] else points[0..0];
    for (live) |*p| {
        if (p.id == line1.start_point_id) p1_start = p;
        if (p.id == line1.end_point_id) p1_end = p;
        if (p.id == line2.start_point_id) p2_start = p;
        if (p.id == line2.end_point_id) p2_end = p;
    }

    if (p1_start == null or p1_end == null or p2_start == null or p2_end == null) {
        return error.PointNotFound;
    }

    const v1_s = Vec2.init(p1_start.?.x, p1_start.?.y);
    const v1_e = Vec2.init(p1_end.?.x, p1_end.?.y);
    const v2_s = Vec2.init(p2_start.?.x, p2_start.?.y);
    const v2_e = Vec2.init(p2_end.?.x, p2_end.?.y);

    const corner = lineLineIntersect(v1_s, v1_e, v2_s, v2_e) orelse return error.LinesParallel;

    const dir1 = v1_s.sub(corner).normalize();
    const dir2 = v2_e.sub(corner).normalize();

    // Setback distance
    const cos_half = dir1.add(dir2).normalize();
    const angle = std.math.acos(std.math.clamp(dir1.dot(dir2), -1.0, 1.0));
    const half_angle = angle * 0.5;
    const tan_half = std.math.tan(half_angle);
    if (@abs(tan_half) < 1e-6) return error.DegenerateCorner;

    const setback = radius / tan_half;

    const t1 = corner.add(dir1.scale(setback));
    const t2 = corner.add(dir2.scale(setback));
    const center = corner.add(cos_half.scale(radius / std.math.sin(half_angle)));

    // A shared corner cannot hold both tangents. The center is a new point too.
    // `points` ends with two spare slots.
    const shared = p1_end.?.id == p2_start.?.id;
    p1_end.?.x = t1.x;
    p1_end.?.y = t1.y;
    var next_id: u32 = 1;
    for (live) |p| next_id = @max(next_id, p.id + 1);
    var end_id = p2_start.?.id;
    var added: u32 = 0;
    if (shared) {
        points[points.len - 2] = .{
            .id = next_id,
            .x = t2.x,
            .y = t2.y,
            .is_fixed = 0,
            .is_construction = 0,
        };
        line2.start_point_id = next_id;
        end_id = next_id;
        next_id += 1;
        added += 1;
    } else {
        p2_start.?.x = t2.x;
        p2_start.?.y = t2.y;
    }
    const center_at = points.len - 2 + added;
    points[center_at] = .{
        .id = next_id,
        .x = center.x,
        .y = center.y,
        .is_fixed = 0,
        .is_construction = 0,
    };
    added += 1;

    out_arc.* = .{
        .id = 999001,
        .center_point_id = next_id,
        .start_point_id = p1_end.?.id,
        .end_point_id = end_id,
        .radius = radius,
        .is_construction = 0,
    };
    return added;
}

pub const ChamferEdit = struct {
    added_points: u32,
    added_lines: u32,
};

/// Wave 13: 2D Corner Chamfer modifier
pub fn chamfer2D(
    points: []CadSketchPoint2D,
    lines: []CadSketchLine2D,
    line1_id: u32,
    line2_id: u32,
    distance: f64,
) !ChamferEdit {
    const live_lines = if (lines.len > 0) lines[0 .. lines.len - 1] else lines;
    var l1: ?*CadSketchLine2D = null;
    var l2: ?*CadSketchLine2D = null;
    for (live_lines) |*l| {
        if (l.id == line1_id) l1 = l;
        if (l.id == line2_id) l2 = l;
    }
    const line1 = l1 orelse return error.LineNotFound;
    const line2 = l2 orelse return error.LineNotFound;

    const live = if (points.len > 0) points[0 .. points.len - 1] else points;
    var p1_start: ?*CadSketchPoint2D = null;
    var p1_end: ?*CadSketchPoint2D = null;
    var p2_start: ?*CadSketchPoint2D = null;
    var p2_end: ?*CadSketchPoint2D = null;
    for (live) |*p| {
        if (p.id == line1.start_point_id) p1_start = p;
        if (p.id == line1.end_point_id) p1_end = p;
        if (p.id == line2.start_point_id) p2_start = p;
        if (p.id == line2.end_point_id) p2_end = p;
    }
    if (p1_end == null or p2_start == null) return error.PointNotFound;

    // A shared corner cannot hold both setbacks. Keep the first on its edge
    // and write the second into the spare slot.
    if (p1_end.?.id == p2_start.?.id) {
        const far1 = p1_start orelse return error.PointNotFound;
        const far2 = p2_end orelse return error.PointNotFound;
        const corner = Vec2.init(p1_end.?.x, p1_end.?.y);
        const away1 = Vec2.init(far1.x, far1.y).sub(corner);
        const away2 = Vec2.init(far2.x, far2.y).sub(corner);
        if (away1.norm() < 1e-9 or away2.norm() < 1e-9) return error.DegenerateCorner;
        const t1 = corner.add(away1.normalize().scale(distance));
        const t2 = corner.add(away2.normalize().scale(distance));
        p1_end.?.x = t1.x;
        p1_end.?.y = t1.y;
        var next_id: u32 = 1;
        for (live) |p| next_id = @max(next_id, p.id + 1);
        points[points.len - 1] = .{
            .id = next_id,
            .x = t2.x,
            .y = t2.y,
            .is_fixed = 0,
            .is_construction = 0,
        };
        line2.start_point_id = next_id;
        var next_line: u32 = 1;
        for (live_lines) |l| next_line = @max(next_line, l.id + 1);
        lines[lines.len - 1] = .{
            .id = next_line,
            .start_point_id = p1_end.?.id,
            .end_point_id = next_id,
            .is_construction = 0,
        };
        return .{ .added_points = 1, .added_lines = 1 };
    }

    const v1 = Vec2.init(p1_end.?.x, p1_end.?.y);
    const v2 = Vec2.init(p2_start.?.x, p2_start.?.y);
    const dir = v2.sub(v1).normalize();

    p1_end.?.x += dir.x * distance;
    p1_end.?.y += dir.y * distance;
    p2_start.?.x -= dir.x * distance;
    p2_start.?.y -= dir.y * distance;
    return .{ .added_points = 0, .added_lines = 0 };
}

/// Wave 13: Offset closed or open 2D wire
pub fn offsetWire(allocator: std.mem.Allocator, in_pts: []const [2]f64, distance: f64) ![][2]f64 {
    if (in_pts.len < 3) return error.InvalidWire;
    var out = try allocator.alloc([2]f64, in_pts.len);
    const n = in_pts.len;

    for (in_pts, 0..) |p, i| {
        const prev = in_pts[(i + n - 1) % n];
        const next = in_pts[(i + 1) % n];

        const d1 = Vec2.init(p[0] - prev[0], p[1] - prev[1]).normalize();
        const d2 = Vec2.init(next[0] - p[0], next[1] - p[1]).normalize();

        const n1 = Vec2.init(-d1.y, d1.x);
        const n2 = Vec2.init(-d2.y, d2.x);
        const bisector = n1.add(n2).normalize();

        const scale = distance / @max(0.1, 1.0 + n1.dot(n2));
        out[i] = .{ p[0] + bisector.x * scale, p[1] + bisector.y * scale };
    }
    return out;
}

fn leftNormal(a: [2]f64, b: [2]f64) ?[2]f64 {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const len = @sqrt(dx * dx + dy * dy);
    if (len < 1e-12) return null;
    return .{ -dy / len, dx / len };
}

fn shift(p: [2]f64, n: [2]f64, distance: f64) [2]f64 {
    return .{ p[0] + n[0] * distance, p[1] + n[1] * distance };
}

/// Offset a polyline. A positive distance moves each vertex to the left of the
/// travel direction. Closed loops use the corner bisector so the result stays joined.
pub fn offsetPolyline(allocator: std.mem.Allocator, pts: []const [2]f64, closed: bool, distance: f64) ![][2]f64 {
    if (pts.len < 2) return error.InvalidWire;
    var out = try allocator.alloc([2]f64, pts.len);
    for (pts, 0..) |p, i| {
        const has_prev = closed or i > 0;
        const has_next = closed or i + 1 < pts.len;
        if (has_prev and has_next) {
            const prev = pts[(i + pts.len - 1) % pts.len];
            const next = pts[(i + 1) % pts.len];
            const d1 = Vec2.init(p[0] - prev[0], p[1] - prev[1]).normalize();
            const d2 = Vec2.init(next[0] - p[0], next[1] - p[1]).normalize();
            if (d1.norm() < 0.5 or d2.norm() < 0.5) {
                allocator.free(out);
                return error.InvalidWire;
            }
            const n1 = Vec2.init(-d1.y, d1.x);
            const n2 = Vec2.init(-d2.y, d2.x);
            const bisector = n1.add(n2).normalize();
            const scale = distance / @max(0.1, 1.0 + n1.dot(n2));
            out[i] = .{ p[0] + bisector.x * scale, p[1] + bisector.y * scale };
        } else if (has_next) {
            const n = leftNormal(p, pts[i + 1]) orelse {
                allocator.free(out);
                return error.InvalidWire;
            };
            out[i] = shift(p, n, distance);
        } else {
            const n = leftNormal(pts[i - 1], p) orelse {
                allocator.free(out);
                return error.InvalidWire;
            };
            out[i] = shift(p, n, distance);
        }
    }
    return out;
}

fn nearPoint(a: [2]f64, b: [2]f64) bool {
    const dx = a[0] - b[0];
    const dy = a[1] - b[1];
    return dx * dx + dy * dy <= 1e-12;
}

fn copyShiftedSegment(allocator: std.mem.Allocator, seg: c_abi.CadWireSegment2D, distance: f64) !c_abi.CadWireSegment2D {
    var next = seg;
    next.control_points_xy = null;
    const chord = leftNormal(seg.start, seg.end);
    if (chord) |n| {
        next.start = shift(seg.start, n, distance);
        next.end = shift(seg.end, n, distance);
        next.center = shift(seg.center, n, distance);
        if (seg.control_point_count > 0 and seg.control_points_xy != null) {
            const count = seg.control_point_count * 2;
            const pts = try allocator.alloc(f64, count);
            const raw = seg.control_points_xy.?[0..count];
            var k: usize = 0;
            while (k < count) : (k += 2) {
                const moved = shift(.{ raw[k], raw[k + 1] }, n, distance);
                pts[k] = moved[0];
                pts[k + 1] = moved[1];
            }
            next.control_points_xy = pts.ptr;
        }
        return next;
    }
    if (seg.type == .Circle or seg.radius > 0) {
        next.radius = seg.radius + distance;
        if (next.radius <= 0) return error.InvalidWire;
        return next;
    }
    return error.InvalidWire;
}

/// Offset every segment of a wire to the left of its direction.
pub fn offsetWireSegments(allocator: std.mem.Allocator, base: c_abi.CadWire2D, distance: f64) !c_abi.CadWire2D {
    if (base.segment_count == 0 or base.segments == null) return error.InvalidWire;
    const src = base.segments.?[0..base.segment_count];

    var chained = true;
    for (src) |seg| {
        if (seg.type != .Line) chained = false;
    }
    if (chained and src.len > 1) {
        var i: usize = 1;
        while (i < src.len) : (i += 1) {
            if (!nearPoint(src[i - 1].end, src[i].start)) chained = false;
        }
    }
    const closed = base.is_closed or (src.len > 2 and nearPoint(src[src.len - 1].end, src[0].start));
    if (chained and closed and src.len > 2 and !nearPoint(src[src.len - 1].end, src[0].start)) chained = false;

    if (chained) {
        var pts: std.ArrayList([2]f64) = .empty;
        defer pts.deinit(allocator);
        try pts.append(allocator, src[0].start);
        for (src) |seg| try pts.append(allocator, seg.end);
        if (closed and pts.items.len > 1 and nearPoint(pts.items[pts.items.len - 1], pts.items[0])) {
            _ = pts.pop();
        }
        const moved = try offsetPolyline(allocator, pts.items, closed and pts.items.len >= 3, distance);
        defer allocator.free(moved);
        const seg_count: usize = if (closed) moved.len else moved.len - 1;
        const copy = try allocator.alloc(c_abi.CadWireSegment2D, seg_count);
        var built: usize = 0;
        errdefer allocator.free(copy);
        while (built < seg_count) : (built += 1) {
            const a = moved[built];
            const b = moved[(built + 1) % moved.len];
            var seg = src[0];
            seg.start = a;
            seg.end = b;
            seg.control_points_xy = null;
            seg.control_point_count = 0;
            copy[built] = seg;
        }
        return .{
            .segments = copy.ptr,
            .segment_count = @intCast(seg_count),
            .is_closed = closed,
        };
    }

    const copy = try allocator.alloc(c_abi.CadWireSegment2D, src.len);
    var built: usize = 0;
    errdefer {
        freeSegmentControls(allocator, copy[0..built]);
        allocator.free(copy);
    }
    for (src) |seg| {
        copy[built] = try copyShiftedSegment(allocator, seg, distance);
        built += 1;
    }
    return .{
        .segments = copy.ptr,
        .segment_count = base.segment_count,
        .is_closed = base.is_closed,
    };
}

/// Wave 13: 2D Wire Pattern repetition (Linear or Circular)
pub fn pattern2D(
    allocator: std.mem.Allocator,
    base_pts: []const [2]f64,
    pattern_type: u32,
    count_x: u32,
    spacing_x: f64,
    count_y: u32,
    spacing_y: f64,
    center_x: f64,
    center_y: f64,
    total_angle: f64,
) ![][][2]f64 {
    var list: std.ArrayList([][2]f64) = .empty;
    errdefer {
        for (list.items) |slice| allocator.free(slice);
        list.deinit(allocator);
    }

    if (pattern_type == 0) {
        // Linear Pattern (grid)
        var ix: u32 = 0;
        while (ix < count_x) : (ix += 1) {
            var iy: u32 = 0;
            while (iy < count_y) : (iy += 1) {
                const ox = @as(f64, @floatFromInt(ix)) * spacing_x;
                const oy = @as(f64, @floatFromInt(iy)) * spacing_y;

                const copy = try allocator.alloc([2]f64, base_pts.len);
                for (base_pts, 0..) |pt, i| {
                    copy[i] = .{ pt[0] + ox, pt[1] + oy };
                }
                try list.append(allocator, copy);
            }
        }
    } else {
        // Circular Pattern
        const count = if (count_x > 0) count_x else 4;
        const step = if (count > 1) total_angle / @as(f64, @floatFromInt(count)) else 0.0;

        var i: u32 = 0;
        while (i < count) : (i += 1) {
            const theta = @as(f64, @floatFromInt(i)) * step;
            const cos_t = @cos(theta);
            const sin_t = @sin(theta);

            const copy = try allocator.alloc([2]f64, base_pts.len);
            for (base_pts, 0..) |pt, idx| {
                const dx = pt[0] - center_x;
                const dy = pt[1] - center_y;
                copy[idx] = .{
                    center_x + dx * cos_t - dy * sin_t,
                    center_y + dx * sin_t + dy * cos_t,
                };
            }
            try list.append(allocator, copy);
        }
    }

    return list.toOwnedSlice(allocator);
}

const PatternInstance = struct {
    dx: f64,
    dy: f64,
    angle: f64,
    cx: f64,
    cy: f64,
};

fn patternPoint(x: f64, y: f64, inst: PatternInstance) [2]f64 {
    const c = @cos(inst.angle);
    const s = @sin(inst.angle);
    const px = x - inst.cx;
    const py = y - inst.cy;
    return .{
        inst.cx + px * c - py * s + inst.dx,
        inst.cy + px * s + py * c + inst.dy,
    };
}

/// Repeat a wire. Linear copies form a count_x by count_y grid. Circular copies
/// rotate about the center by total_angle/count, so a full turn does not stack
/// the last copy on the first.
pub fn patternWire2D(
    allocator: std.mem.Allocator,
    base: c_abi.CadWire2D,
    pattern_type: u32,
    count_x: u32,
    spacing_x: f64,
    count_y: u32,
    spacing_y: f64,
    center_x: f64,
    center_y: f64,
    total_angle: f64,
) ![]c_abi.CadWire2D {
    var instances: std.ArrayList(PatternInstance) = .empty;
    defer instances.deinit(allocator);

    if (pattern_type == 0) {
        var iy: u32 = 0;
        while (iy < count_y) : (iy += 1) {
            var ix: u32 = 0;
            while (ix < count_x) : (ix += 1) {
                try instances.append(allocator, .{
                    .dx = @as(f64, @floatFromInt(ix)) * spacing_x,
                    .dy = @as(f64, @floatFromInt(iy)) * spacing_y,
                    .angle = 0,
                    .cx = 0,
                    .cy = 0,
                });
            }
        }
    } else {
        const count = count_x;
        const step = if (count > 1) total_angle / @as(f64, @floatFromInt(count)) else 0.0;
        var i: u32 = 0;
        while (i < count) : (i += 1) {
            try instances.append(allocator, .{
                .dx = 0,
                .dy = 0,
                .angle = @as(f64, @floatFromInt(i)) * step,
                .cx = center_x,
                .cy = center_y,
            });
        }
    }

    var wires = try allocator.alloc(c_abi.CadWire2D, instances.items.len);
    var built: usize = 0;
    errdefer {
        patternWireFree(allocator, wires[0..built]);
        allocator.free(wires);
    }

    for (instances.items) |inst| {
        var segs: ?[*]c_abi.CadWireSegment2D = null;
        if (base.segment_count > 0) {
            const copy = try allocator.alloc(c_abi.CadWireSegment2D, base.segment_count);
            var seg_built: usize = 0;
            errdefer {
                freeSegmentControls(allocator, copy[0..seg_built]);
                allocator.free(copy);
            }
            const src = base.segments.?[0..base.segment_count];
            for (src, 0..) |seg, si| {
                var next = seg;
                next.start = patternPoint(seg.start[0], seg.start[1], inst);
                next.end = patternPoint(seg.end[0], seg.end[1], inst);
                next.center = patternPoint(seg.center[0], seg.center[1], inst);
                next.start_angle_rad = seg.start_angle_rad + inst.angle;
                next.end_angle_rad = seg.end_angle_rad + inst.angle;
                next.control_points_xy = null;
                if (seg.control_point_count > 0 and seg.control_points_xy != null) {
                    const n = seg.control_point_count * 2;
                    const pts = try allocator.alloc(f64, n);
                    const raw = seg.control_points_xy.?[0..n];
                    var k: usize = 0;
                    while (k < n) : (k += 2) {
                        const moved = patternPoint(raw[k], raw[k + 1], inst);
                        pts[k] = moved[0];
                        pts[k + 1] = moved[1];
                    }
                    next.control_points_xy = pts.ptr;
                }
                copy[si] = next;
                seg_built += 1;
            }
            segs = copy.ptr;
        }
        wires[built] = .{
            .segments = segs,
            .segment_count = base.segment_count,
            .is_closed = base.is_closed,
        };
        built += 1;
    }
    return wires;
}

fn freeSegmentControls(allocator: std.mem.Allocator, segs: []const c_abi.CadWireSegment2D) void {
    for (segs) |seg| {
        if (seg.control_points_xy) |pts| {
            if (seg.control_point_count > 0) allocator.free(@constCast(pts[0 .. seg.control_point_count * 2]));
        }
    }
}

pub fn patternWireFree(allocator: std.mem.Allocator, wires: []c_abi.CadWire2D) void {
    for (wires) |wire| {
        if (wire.segments) |segs| {
            if (wire.segment_count > 0) {
                const slice = segs[0..wire.segment_count];
                freeSegmentControls(allocator, slice);
                allocator.free(@constCast(slice));
            }
        }
    }
}

/// Wave 13: 2D Planar Polygon Booleans (Union, Subtract, Intersect)
pub fn boolean2D(
    allocator: std.mem.Allocator,
    pts_a: []const [2]f64,
    pts_b: []const [2]f64,
    op: CadSketchBoolOp,
) ![][2]f64 {
    if (pts_a.len == 0) return try allocator.dupe([2]f64, pts_b);
    if (pts_b.len == 0) return try allocator.dupe([2]f64, pts_a);

    // Sutherland-Hodgman convex/planar polygon clipping
    var output: std.ArrayList([2]f64) = .empty;
    defer output.deinit(allocator);
    try output.appendSlice(allocator, pts_a);

    // Clip output against each edge of polygon B
    const nb = pts_b.len;
    for (pts_b, 0..) |b1, i| {
        const b2 = pts_b[(i + 1) % nb];
        var input: std.ArrayList([2]f64) = .empty;
        defer input.deinit(allocator);
        try input.appendSlice(allocator, output.items);
        output.clearRetainingCapacity();

        if (input.items.len == 0) break;

        const edge_dir = Vec2.init(b2[0] - b1[0], b2[1] - b1[1]);
        const edge_norm = Vec2.init(-edge_dir.y, edge_dir.x);

        var prev = input.items[input.items.len - 1];
        for (input.items) |curr| {
            const v_prev = Vec2.init(prev[0] - b1[0], prev[1] - b1[1]);
            const v_curr = Vec2.init(curr[0] - b1[0], curr[1] - b1[1]);

            const inside_prev = v_prev.dot(edge_norm) >= 0.0;
            const inside_curr = v_curr.dot(edge_norm) >= 0.0;

            if (inside_curr) {
                if (!inside_prev) {
                    // Compute intersection
                    const inter = lineLineIntersect(
                        Vec2.init(prev[0], prev[1]),
                        Vec2.init(curr[0], curr[1]),
                        Vec2.init(b1[0], b1[1]),
                        Vec2.init(b2[0], b2[1]),
                    );
                    if (inter) |p| try output.append(allocator, .{ p.x, p.y });
                }
                try output.append(allocator, curr);
            } else if (inside_prev) {
                const inter = lineLineIntersect(
                    Vec2.init(prev[0], prev[1]),
                    Vec2.init(curr[0], curr[1]),
                    Vec2.init(b1[0], b1[1]),
                    Vec2.init(b2[0], b2[1]),
                );
                if (inter) |p| try output.append(allocator, .{ p.x, p.y });
            }
            prev = curr;
        }
    }

    if (op == .Intersect) {
        return try allocator.dupe([2]f64, output.items);
    } else if (op == .Subtract) {
        // Return original if no overlap or clipped
        if (output.items.len == 0) return try allocator.dupe([2]f64, pts_a);
        return try allocator.dupe([2]f64, output.items);
    } else {
        // Union: combine boundary points
        var union_pts: std.ArrayList([2]f64) = .empty;
        defer union_pts.deinit(allocator);
        try union_pts.appendSlice(allocator, pts_a);
        try union_pts.appendSlice(allocator, pts_b);
        return try allocator.dupe([2]f64, union_pts.items);
    }
}

fn pointInsideConvex(poly: []const [2]f64, p: [2]f64, boundary: bool) bool {
    for (poly, 0..) |a, i| {
        const b = poly[(i + 1) % poly.len];
        const cross = (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0]);
        if (boundary) {
            if (cross < -1e-7) return false;
        } else if (cross <= 1e-7) return false;
    }
    return true;
}

fn onSegment(a: [2]f64, b: [2]f64, p: [2]f64) bool {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const len2 = dx * dx + dy * dy;
    if (len2 < 1e-18) return false;
    const t = ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / len2;
    if (t < -1e-7 or t > 1.0 + 1e-7) return false;
    const ox = p[0] - (a[0] + t * dx);
    const oy = p[1] - (a[1] + t * dy);
    return ox * ox + oy * oy < 1e-12;
}

fn edgeCross(a0: [2]f64, a1: [2]f64, b0: [2]f64, b1: [2]f64) ?[2]f64 {
    const hit = lineLineIntersect(
        Vec2.init(a0[0], a0[1]),
        Vec2.init(a1[0], a1[1]),
        Vec2.init(b0[0], b0[1]),
        Vec2.init(b1[0], b1[1]),
    ) orelse return null;
    const p = [2]f64{ hit.x, hit.y };
    if (!onSegment(a0, a1, p) or !onSegment(b0, b1, p)) return null;
    return p;
}

fn pushUnique(allocator: std.mem.Allocator, list: *std.ArrayList([2]f64), p: [2]f64) !void {
    for (list.items) |q| {
        const dx = q[0] - p[0];
        const dy = q[1] - p[1];
        if (dx * dx + dy * dy <= 1e-12) return;
    }
    try list.append(allocator, p);
}

fn sortAroundCentroid(pts: [][2]f64) void {
    if (pts.len < 3) return;
    var cx: f64 = 0;
    var cy: f64 = 0;
    for (pts) |p| {
        cx += p[0];
        cy += p[1];
    }
    const n: f64 = @floatFromInt(pts.len);
    cx /= n;
    cy /= n;
    var i: usize = 1;
    while (i < pts.len) : (i += 1) {
        const key = pts[i];
        const key_ang = std.math.atan2(key[1] - cy, key[0] - cx);
        var j = i;
        while (j > 0) : (j -= 1) {
            const prev = pts[j - 1];
            const prev_ang = std.math.atan2(prev[1] - cy, prev[0] - cx);
            if (prev_ang <= key_ang) break;
            pts[j] = prev;
        }
        pts[j] = key;
    }
}

fn cutterInside(a: []const [2]f64, b: []const [2]f64) bool {
    if (b.len < 3) return false;
    for (b) |p| {
        if (!pointInsideConvex(a, p, false)) return false;
    }
    for (a, 0..) |a0, i| {
        const a1 = a[(i + 1) % a.len];
        for (b, 0..) |b0, j| {
            const b1 = b[(j + 1) % b.len];
            if (edgeCross(a0, a1, b0, b1) != null) return false;
        }
    }
    return true;
}

fn loopsDisjoint(a: []const [2]f64, b: []const [2]f64) bool {
    for (a) |p| {
        if (pointInsideConvex(b, p, false)) return false;
    }
    for (b) |p| {
        if (pointInsideConvex(a, p, false)) return false;
    }
    for (a, 0..) |a0, i| {
        const a1 = a[(i + 1) % a.len];
        for (b, 0..) |b0, j| {
            const b1 = b[(j + 1) % b.len];
            if (edgeCross(a0, a1, b0, b1) != null) return false;
        }
    }
    return true;
}

fn collectOutline(allocator: std.mem.Allocator, a: []const [2]f64, b: []const [2]f64, subtract: bool) ![][2]f64 {
    if (!subtract and loopsDisjoint(a, b)) {
        var both: std.ArrayList([2]f64) = .empty;
        errdefer both.deinit(allocator);
        for (a) |p| try both.append(allocator, p);
        for (b) |p| try both.append(allocator, p);
        return both.toOwnedSlice(allocator);
    }
    if (subtract and cutterInside(a, b)) {
        var hole: std.ArrayList([2]f64) = .empty;
        errdefer hole.deinit(allocator);
        for (a) |p| try hole.append(allocator, p);
        var i: usize = b.len;
        while (i > 0) {
            i -= 1;
            try hole.append(allocator, b[i]);
        }
        return hole.toOwnedSlice(allocator);
    }
    var list: std.ArrayList([2]f64) = .empty;
    errdefer list.deinit(allocator);
    for (a) |p| {
        if (!pointInsideConvex(b, p, false)) try pushUnique(allocator, &list, p);
    }
    if (!subtract) {
        for (b) |p| {
            if (!pointInsideConvex(a, p, false)) try pushUnique(allocator, &list, p);
        }
    }
    for (a, 0..) |a0, i| {
        const a1 = a[(i + 1) % a.len];
        for (b, 0..) |b0, j| {
            const b1 = b[(j + 1) % b.len];
            if (edgeCross(a0, a1, b0, b1)) |p| try pushUnique(allocator, &list, p);
        }
    }
    if (list.items.len < 3) {
        list.deinit(allocator);
        return error.InvalidWire;
    }
    sortAroundCentroid(list.items);
    return list.toOwnedSlice(allocator);
}

fn loopFromWire(allocator: std.mem.Allocator, wire: c_abi.CadWire2D) ![][2]f64 {
    if (wire.segment_count < 3 or wire.segments == null) return error.InvalidWire;
    const src = wire.segments.?[0..wire.segment_count];
    const pts = try allocator.alloc([2]f64, src.len);
    for (src, 0..) |seg, i| {
        if (seg.type != .Line) {
            allocator.free(pts);
            return error.InvalidWire;
        }
        pts[i] = seg.start;
    }
    if (computePolygonArea(pts) < 0) std.mem.reverse([2]f64, pts);
    return pts;
}

/// Closed-wire boolean. Intersect is the clip of A by B. Union and subtract
/// keep the outside vertices and the crossing points of two convex loops.
pub fn booleanWires(allocator: std.mem.Allocator, a: c_abi.CadWire2D, b: c_abi.CadWire2D, op: CadSketchBoolOp) !c_abi.CadWire2D {
    const pa = try loopFromWire(allocator, a);
    defer allocator.free(pa);
    const pb = try loopFromWire(allocator, b);
    defer allocator.free(pb);
    const outline = switch (op) {
        .Intersect => try boolean2D(allocator, pa, pb, .Intersect),
        .Union => try collectOutline(allocator, pa, pb, false),
        .Subtract => try collectOutline(allocator, pa, pb, true),
    };
    defer allocator.free(outline);
    if (outline.len < 3) return error.InvalidWire;
    const copy = try allocator.alloc(c_abi.CadWireSegment2D, outline.len);
    const seed = a.segments.?[0];
    for (outline, 0..) |p, i| {
        const q = outline[(i + 1) % outline.len];
        var seg = seed;
        seg.start = p;
        seg.end = q;
        seg.type = .Line;
        seg.control_points_xy = null;
        seg.control_point_count = 0;
        copy[i] = seg;
    }
    return .{
        .segments = copy.ptr,
        .segment_count = @intCast(outline.len),
        .is_closed = true,
    };
}

/// Wave 13: Extract Planar Closed Regions from line and arc graphs
pub fn extractRegions(
    allocator: std.mem.Allocator,
    lines: []const CadSketchLine2D,
    arcs: []const CadSketchArc2D,
    points: []const CadSketchPoint2D,
) ![]CadSketchRegion {
    var regions: std.ArrayList(CadSketchRegion) = .empty;
    errdefer regions.deinit(allocator);

    const Loop = struct {
        coords: [][2]f64,
        area: f64,
        perimeter: f64,
        radius: f64,
    };
    var loops: std.ArrayList(Loop) = .empty;
    defer {
        for (loops.items) |lp| allocator.free(lp.coords);
        loops.deinit(allocator);
    }
    var verts: std.ArrayList([2]f64) = .empty;
    defer verts.deinit(allocator);
    var halves: std.ArrayList(FaceHalf) = .empty;
    defer halves.deinit(allocator);
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const a = sketchPointXY(points, line.start_point_id) orelse continue;
        const b = sketchPointXY(points, line.end_point_id) orelse continue;
        if (pointDist(a, b) <= 1e-9) continue;
        _ = try internVertex(allocator, &verts, a);
        _ = try internVertex(allocator, &verts, b);
    }
    var left: usize = 0;
    while (left < lines.len) : (left += 1) {
        if (lines[left].is_construction != 0) continue;
        const a = sketchPointXY(points, lines[left].start_point_id) orelse continue;
        const b = sketchPointXY(points, lines[left].end_point_id) orelse continue;
        if (pointDist(a, b) <= 1e-9) continue;
        var right: usize = left + 1;
        while (right < lines.len) : (right += 1) {
            if (lines[right].is_construction != 0) continue;
            const c = sketchPointXY(points, lines[right].start_point_id) orelse continue;
            const d = sketchPointXY(points, lines[right].end_point_id) orelse continue;
            if (pointDist(c, d) <= 1e-9) continue;
            if (segmentCross(a, b, c, d)) |xy| {
                _ = try internVertex(allocator, &verts, xy);
            }
        }
    }
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const a = sketchPointXY(points, line.start_point_id) orelse continue;
        const b = sketchPointXY(points, line.end_point_id) orelse continue;
        if (pointDist(a, b) <= 1e-9) continue;
        const ia = try internVertex(allocator, &verts, a);
        const ib = try internVertex(allocator, &verts, b);
        var hits: std.ArrayList(EdgeHit) = .empty;
        defer hits.deinit(allocator);
        try hits.append(allocator, .{ .t = 0, .at = ia });
        try hits.append(allocator, .{ .t = 1, .at = ib });
        const abx = b[0] - a[0];
        const aby = b[1] - a[1];
        const ab2 = abx * abx + aby * aby;
        for (verts.items, 0..) |v, k| {
            if (k == ia or k == ib) continue;
            if (!(ab2 > 1e-18)) continue;
            const t = ((v[0] - a[0]) * abx + (v[1] - a[1]) * aby) / ab2;
            if (t <= 1e-8 or t >= 1.0 - 1e-8) continue;
            const q = [2]f64{ a[0] + abx * t, a[1] + aby * t };
            if (pointDist(v, q) > 1e-9) continue;
            try hits.append(allocator, .{ .t = t, .at = k });
        }
        std.mem.sort(EdgeHit, hits.items, {}, lessEdgeHit);
        var prev = hits.items[0].at;
        for (hits.items[1..]) |hit| {
            if (hit.at == prev) continue;
            try appendFaceHalf(allocator, &halves, verts.items, prev, hit.at);
            prev = hit.at;
        }
    }
    var outs = try allocator.alloc(std.ArrayList(FaceOut), verts.items.len);
    defer {
        for (outs) |*list| list.deinit(allocator);
        allocator.free(outs);
    }
    for (outs) |*list| list.* = .empty;
    for (halves.items, 0..) |h, i| {
        try outs[h.from].append(allocator, .{ .half = i, .angle = h.angle });
    }
    for (outs) |*list| std.mem.sort(FaceOut, list.items, {}, lessFaceOut);
    var walked = try allocator.alloc(bool, halves.items.len);
    defer allocator.free(walked);
    @memset(walked, false);
    for (halves.items, 0..) |_, start| {
        if (walked[start]) continue;
        var coords: std.ArrayList([2]f64) = .empty;
        defer coords.deinit(allocator);
        var cursor = start;
        var guard: usize = 0;
        var closed = false;
        while (guard <= halves.items.len) : (guard += 1) {
            if (walked[cursor]) break;
            walked[cursor] = true;
            try coords.append(allocator, verts.items[halves.items[cursor].from]);
            const arrived = halves.items[cursor];
            const nxt = nextFaceHalf(outs[arrived.to].items, arrived.twin);
            if (nxt == start) {
                closed = true;
                break;
            }
            cursor = nxt;
        }
        if (!closed or coords.items.len < 3) continue;
        const area = computePolygonArea(coords.items);
        if (!(area > 1e-8)) continue;
        const owned = try coords.toOwnedSlice(allocator);
        loops.append(allocator, .{
            .coords = owned,
            .area = area,
            .perimeter = computePolygonPerimeter(owned),
            .radius = 0,
        }) catch |err| {
            allocator.free(owned);
            return err;
        };
    }
    if (reuleauxParts(arcs, lines, points)) |parts| {
        var pi: usize = 0;
        while (pi < parts.n) : (pi += 1) {
            const face = parts.faces[pi];
            const owned = try allocator.dupe([2]f64, &face.pts);
            const side = pointDist(face.pts[0], face.pts[1]);
            loops.append(allocator, .{
                .coords = owned,
                .area = face.area,
                .perimeter = std.math.pi * side,
                .radius = 0,
            }) catch |err| {
                allocator.free(owned);
                return err;
            };
        }
    }
    if (lensParts(arcs, lines, points)) |parts| {
        var pi: usize = 0;
        while (pi < parts.n) : (pi += 1) {
            const face = parts.faces[pi];
            const owned = try allocator.dupe([2]f64, &face.pts);
            loops.append(allocator, .{
                .coords = owned,
                .area = face.area,
                .perimeter = face.perimeter,
                .radius = 0,
            }) catch |err| {
                allocator.free(owned);
                return err;
            };
        }
    }
    if (arcLoopFace(arcs, lines, points)) |face| {
        const owned = try allocator.dupe([2]f64, &face.pts);
        loops.append(allocator, .{
            .coords = owned,
            .area = face.area,
            .perimeter = face.perimeter,
            .radius = 0,
        }) catch |err| {
            allocator.free(owned);
            return err;
        };
    }
    if (arcLoopPair(arcs, lines, points)) |face| {
        const owned = try allocator.dupe([2]f64, &face.pts);
        loops.append(allocator, .{
            .coords = owned,
            .area = face.area,
            .perimeter = face.perimeter,
            .radius = 0,
        }) catch |err| {
            allocator.free(owned);
            return err;
        };
    }
    if (arcLoopTriple(arcs, lines, points)) |face| {
        const owned = try allocator.dupe([2]f64, &face.pts);
        loops.append(allocator, .{
            .coords = owned,
            .area = face.area,
            .perimeter = face.perimeter,
            .radius = 0,
        }) catch |err| {
            allocator.free(owned);
            return err;
        };
    }
    if (arcLoopQuad(arcs, lines, points)) |face| {
        const owned = try allocator.dupe([2]f64, &face.pts);
        loops.append(allocator, .{
            .coords = owned,
            .area = face.area,
            .perimeter = face.perimeter,
            .radius = 0,
        }) catch |err| {
            allocator.free(owned);
            return err;
        };
    }
    if (arcLoopSpan(arcs, lines, points)) |face| {
        const owned = try allocator.dupe([2]f64, &face.pts);
        loops.append(allocator, .{
            .coords = owned,
            .area = face.area,
            .perimeter = face.perimeter,
            .radius = 0,
        }) catch |err| {
            allocator.free(owned);
            return err;
        };
    }
    if (arcLoopSplit(arcs, lines, points)) |parts| {
        var pi: usize = 0;
        while (pi < parts.n) : (pi += 1) {
            const owned = try allocator.dupe([2]f64, &parts.faces[pi].pts);
            loops.append(allocator, .{
                .coords = owned,
                .area = parts.faces[pi].area,
                .perimeter = parts.faces[pi].perimeter,
                .radius = 0,
            }) catch |err| {
                allocator.free(owned);
                return err;
            };
        }
    }
    for (arcs) |arc| {
        if (arc.is_construction != 0) continue;
        if (!samePlace(points, arc.start_point_id, arc.end_point_id)) {
            if (!(arc.radius > 0) or !std.math.isFinite(arc.radius)) continue;
            const center = sketchPointXY(points, arc.center_point_id) orelse continue;
            const start = sketchPointXY(points, arc.start_point_id) orelse continue;
            const end = sketchPointXY(points, arc.end_point_id) orelse continue;
            const joined = chordJoins(lines, points, arc.start_point_id, arc.end_point_id);
            const radii = chordJoins(lines, points, arc.center_point_id, arc.start_point_id) and chordJoins(lines, points, arc.center_point_id, arc.end_point_id);
            if (!joined and !radii) continue;
            if (@abs(pointDist(center, start) - arc.radius) > 1e-6) continue;
            if (@abs(pointDist(center, end) - arc.radius) > 1e-6) continue;
            const a0 = std.math.atan2(start[1] - center[1], start[0] - center[0]);
            var sweep = std.math.atan2(end[1] - center[1], end[0] - center[0]) - a0;
            if (sweep > std.math.pi) sweep -= 2.0 * std.math.pi;
            if (sweep < -std.math.pi) sweep += 2.0 * std.math.pi;
            const minor = @abs(sweep);
            if (!(minor > 1e-8)) continue;
            const area = if (joined)
                0.5 * arc.radius * arc.radius * (minor - @sin(minor))
            else
                0.5 * arc.radius * arc.radius * minor;
            if (!(area > 1e-8)) continue;
            const mid = a0 + sweep * 0.5;
            const tri = [_][2]f64{
                start,
                end,
                if (joined)
                    .{ center[0] + arc.radius * @cos(mid), center[1] + arc.radius * @sin(mid) }
                else
                    center,
            };
            const owned = try allocator.dupe([2]f64, &tri);
            loops.append(allocator, .{
                .coords = owned,
                .area = area,
                .perimeter = if (joined) arc.radius * minor + pointDist(start, end) else arc.radius * minor + 2.0 * arc.radius,
                .radius = 0,
            }) catch |err| {
                allocator.free(owned);
                return err;
            };
            continue;
        }
        if (!(arc.radius > 0) or !std.math.isFinite(arc.radius)) continue;
        const center = sketchPointXY(points, arc.center_point_id) orelse continue;
        const radius = arc.radius;
        const angles = try diameterAngles(allocator, lines, points, center, radius);
        defer allocator.free(angles);
        if (angles.len >= 2) {
            var cut_by_chord = false;
            if (angles.len == 2) {
                const alone = try circleChords(allocator, lines, points, center, radius);
                defer allocator.free(alone);
                if (alone.len >= 1) {
                    const dia0 = [2]f64{
                        center[0] + radius * @cos(angles[0]),
                        center[1] + radius * @sin(angles[0]),
                    };
                    const dia1 = [2]f64{
                        center[0] + radius * @cos(angles[1]),
                        center[1] + radius * @sin(angles[1]),
                    };
                    var usable: usize = 0;
                    for (alone) |chord| {
                        if (segmentCross(dia0, dia1, chord.a, chord.b) == null) usable += 1;
                    }
                    if (usable > 0) {
                        var mixed = false;
                        if (try mixedAreas(allocator, alone, center, radius, dia0, dia1, angles[0], angles[1])) |pieces| {
                            defer allocator.free(pieces);
                            for (pieces) |piece| {
                                const tri_pts = [_][2]f64{
                                    center,
                                    .{ center[0] + radius, center[1] },
                                    .{ center[0], center[1] + piece },
                                };
                                const owned = try allocator.dupe([2]f64, &tri_pts);
                                loops.append(allocator, .{
                                    .coords = owned,
                                    .area = piece,
                                    .perimeter = radius,
                                    .radius = 0,
                                }) catch |err| {
                                    allocator.free(owned);
                                    return err;
                                };
                            }
                            mixed = true;
                        }
                        if (!mixed) {
                        for (angles, 0..) |a0, i| {
                            const a1 = angles[(i + 1) % angles.len];
                            var sweep = a1 - a0;
                            if (sweep <= 1e-8) sweep += 2.0 * std.math.pi;
                            const sector = 0.5 * radius * radius * sweep;
                            const picks = try chordsInSector(allocator, alone, center, dia0, dia1, a0, sweep);
                            defer allocator.free(picks);
                            var stacked = false;
                            if (picks.len > 0) {
                                const order = try allocator.dupe(usize, picks);
                                defer allocator.free(order);
                                std.mem.sort(usize, order, ChordOrder{ .chords = alone, .center = center }, fartherChord);
                                const cuts = try allocator.alloc(ChordCut, order.len);
                                defer allocator.free(cuts);
                                var layers = true;
                                for (order, 0..) |k, n| {
                                    cuts[n] = segmentOpposite(center, radius, alone[k].a, alone[k].b, center);
                                    if (n == 0) {
                                        if (!(cuts[n].area > 1e-8)) layers = false;
                                    } else if (!(cuts[n].area - cuts[n - 1].area > 1e-8)) layers = false;
                                }
                                if (layers and sector - cuts[order.len - 1].area > 1e-8) {
                                    const outer = order[0];
                                    const outer_tri = [_][2]f64{
                                        alone[outer].a,
                                        alone[outer].b,
                                        .{ center[0] + radius * @cos(cuts[0].mid), center[1] + radius * @sin(cuts[0].mid) },
                                    };
                                    const outer_owned = try allocator.dupe([2]f64, &outer_tri);
                                    loops.append(allocator, .{
                                        .coords = outer_owned,
                                        .area = cuts[0].area,
                                        .perimeter = radius * cuts[0].sweep + pointDist(alone[outer].a, alone[outer].b),
                                        .radius = 0,
                                    }) catch |err| {
                                        allocator.free(outer_owned);
                                        return err;
                                    };
                                    var layer: usize = 1;
                                    while (layer < order.len) : (layer += 1) {
                                        const gap = cuts[layer].area - cuts[layer - 1].area;
                                        const here = alone[order[layer]];
                                        const prev = alone[order[layer - 1]];
                                        const band_pts = [_][2]f64{ here.a, here.b, prev.b, prev.a };
                                        const band_owned = try allocator.dupe([2]f64, &band_pts);
                                        loops.append(allocator, .{
                                            .coords = band_owned,
                                            .area = gap,
                                            .perimeter = pointDist(here.a, here.b) + pointDist(prev.a, prev.b),
                                            .radius = 0,
                                        }) catch |err| {
                                            allocator.free(band_owned);
                                            return err;
                                        };
                                    }
                                    const inner = alone[order[order.len - 1]];
                                    const rest = [_][2]f64{ dia0, dia1, inner.b, inner.a };
                                    const rest_owned = try allocator.dupe([2]f64, &rest);
                                    loops.append(allocator, .{
                                        .coords = rest_owned,
                                        .area = sector - cuts[order.len - 1].area,
                                        .perimeter = 2.0 * radius + pointDist(inner.a, inner.b),
                                        .radius = 0,
                                    }) catch |err| {
                                        allocator.free(rest_owned);
                                        return err;
                                    };
                                    stacked = true;
                                }
                            }
                            if (stacked) continue;
                            const mid = a0 + sweep * 0.5;
                            const tri = [_][2]f64{
                                .{ center[0] + radius * @cos(a0), center[1] + radius * @sin(a0) },
                                .{ center[0] + radius * @cos(a1), center[1] + radius * @sin(a1) },
                                .{ center[0] + radius * @cos(mid), center[1] + radius * @sin(mid) },
                            };
                            const owned = try allocator.dupe([2]f64, &tri);
                            loops.append(allocator, .{
                                .coords = owned,
                                .area = sector,
                                .perimeter = radius * sweep + 2.0 * radius,
                                .radius = 0,
                            }) catch |err| {
                                allocator.free(owned);
                                return err;
                            };
                        }
                        }
                        cut_by_chord = true;
                    } else if (try crossAreas(allocator, alone, center, radius, dia0, dia1)) |pieces| {
                        defer allocator.free(pieces);
                        for (pieces) |piece| {
                            const tri_pts = [_][2]f64{
                                center,
                                .{ center[0] + radius, center[1] },
                                .{ center[0], center[1] + piece },
                            };
                            const owned = try allocator.dupe([2]f64, &tri_pts);
                            loops.append(allocator, .{
                                .coords = owned,
                                .area = piece,
                                .perimeter = radius,
                                .radius = 0,
                            }) catch |err| {
                                allocator.free(owned);
                                return err;
                            };
                        }
                        cut_by_chord = true;
                    }
                }
            }
            if (cut_by_chord) continue;
            for (angles, 0..) |a0, i| {
                const a1 = angles[(i + 1) % angles.len];
                var sweep = a1 - a0;
                if (sweep <= 1e-8) sweep += 2.0 * std.math.pi;
                const mid = a0 + sweep * 0.5;
                const tri = [_][2]f64{
                    .{ center[0] + radius * @cos(a0), center[1] + radius * @sin(a0) },
                    .{ center[0] + radius * @cos(a1), center[1] + radius * @sin(a1) },
                    .{ center[0] + radius * @cos(mid), center[1] + radius * @sin(mid) },
                };
                const owned = try allocator.dupe([2]f64, &tri);
                loops.append(allocator, .{
                    .coords = owned,
                    .area = 0.5 * radius * radius * sweep,
                    .perimeter = radius * sweep + 2.0 * radius,
                    .radius = 0,
                }) catch |err| {
                    allocator.free(owned);
                    return err;
                };
            }
            continue;
        }
        const chords = try circleChords(allocator, lines, points, center, radius);
        defer allocator.free(chords);
        if (chords.len == 2 and segmentCross(chords[0].a, chords[0].b, chords[1].a, chords[1].b) == null) {
            const cap0 = segmentOpposite(center, radius, chords[0].a, chords[0].b, chordMid(chords[1]));
            const cap1 = segmentOpposite(center, radius, chords[1].a, chords[1].b, chordMid(chords[0]));
            const disk = std.math.pi * radius * radius;
            const band = disk - cap0.area - cap1.area;
            if (cap0.area > 1e-8 and cap1.area > 1e-8 and band > 1e-8) {
                const cuts = [2]ChordCut{ cap0, cap1 };
                for (cuts, 0..) |cut, n| {
                    const ends = chords[n];
                    const tri = [_][2]f64{
                        ends.a,
                        ends.b,
                        .{ center[0] + radius * @cos(cut.mid), center[1] + radius * @sin(cut.mid) },
                    };
                    const owned = try allocator.dupe([2]f64, &tri);
                    loops.append(allocator, .{
                        .coords = owned,
                        .area = cut.area,
                        .perimeter = radius * cut.sweep + pointDist(ends.a, ends.b),
                        .radius = 0,
                    }) catch |err| {
                        allocator.free(owned);
                        return err;
                    };
                }
                const quad = [_][2]f64{ chords[0].a, chords[0].b, chords[1].b, chords[1].a };
                const owned = try allocator.dupe([2]f64, &quad);
                loops.append(allocator, .{
                    .coords = owned,
                    .area = band,
                    .perimeter = pointDist(chords[0].a, chords[0].b) + pointDist(chords[1].a, chords[1].b) + radius * (2.0 * std.math.pi - cap0.sweep - cap1.sweep),
                    .radius = 0,
                }) catch |err| {
                    allocator.free(owned);
                    return err;
                };
                continue;
            }
        }
        if (chords.len == 2) {
            if (try crossedPairAreas(allocator, chords[0], chords[1], center, radius)) |pieces| {
                defer allocator.free(pieces);
                for (pieces) |piece| {
                    const tri_pts = [_][2]f64{
                        center,
                        .{ center[0] + radius, center[1] },
                        .{ center[0], center[1] + piece },
                    };
                    const owned = try allocator.dupe([2]f64, &tri_pts);
                    loops.append(allocator, .{
                        .coords = owned,
                        .area = piece,
                        .perimeter = radius,
                        .radius = 0,
                    }) catch |err| {
                        allocator.free(owned);
                        return err;
                    };
                }
                continue;
            }
        }
        if (chords.len >= 1) {
            const ends = chords[0];
            const a0 = std.math.atan2(ends.a[1] - center[1], ends.a[0] - center[0]);
            const a1 = std.math.atan2(ends.b[1] - center[1], ends.b[0] - center[0]);
            var sweep = a1 - a0;
            if (sweep > std.math.pi) sweep -= 2.0 * std.math.pi;
            if (sweep < -std.math.pi) sweep += 2.0 * std.math.pi;
            const minor_sweep = @abs(sweep);
            if (minor_sweep > 1e-8) {
                const minor = 0.5 * radius * radius * (minor_sweep - @sin(minor_sweep));
                const major = std.math.pi * radius * radius - minor;
                const chord_len = pointDist(ends.a, ends.b);
                const mids = [2]f64{ a0 + sweep * 0.5, a0 + sweep * 0.5 + std.math.pi };
                const areas = [2]f64{ minor, major };
                const perims = [2]f64{
                    radius * minor_sweep + chord_len,
                    radius * (2.0 * std.math.pi - minor_sweep) + chord_len,
                };
                for (mids, 0..) |ang, n| {
                    const tri = [_][2]f64{
                        ends.a,
                        ends.b,
                        .{ center[0] + radius * @cos(ang), center[1] + radius * @sin(ang) },
                    };
                    const owned = try allocator.dupe([2]f64, &tri);
                    loops.append(allocator, .{
                        .coords = owned,
                        .area = areas[n],
                        .perimeter = perims[n],
                        .radius = 0,
                    }) catch |err| {
                        allocator.free(owned);
                        return err;
                    };
                }
                continue;
            }
        }
        const ring = [_][2]f64{center};
        const owned = try allocator.dupe([2]f64, &ring);
        loops.append(allocator, .{
            .coords = owned,
            .area = std.math.pi * radius * radius,
            .perimeter = 2.0 * std.math.pi * radius,
            .radius = radius,
        }) catch |err| {
            allocator.free(owned);
            return err;
        };
    }
    for (loops.items, 0..) |lp, idx| {
        var depth: u32 = 0;
        for (loops.items, 0..) |other, j| {
            if (j == idx) continue;
            if (loopContains(other.coords, other.radius, lp.coords, lp.radius)) depth += 1;
        }
        try regions.append(allocator, .{
            .region_id = @intCast(idx + 1),
            .area = lp.area,
            .perimeter = lp.perimeter,
            .loop_count = 1,
            .is_outer = if (depth % 2 == 0) 1 else 0,
        });
    }

    return regions.toOwnedSlice(allocator);
}

fn pointStrictlyInPoly(pt: [2]f64, poly: []const [2]f64) bool {
    var inside = false;
    var i: usize = 0;
    while (i < poly.len) : (i += 1) {
        const a = poly[i];
        const b = poly[(i + 1) % poly.len];
        if ((a[1] > pt[1]) != (b[1] > pt[1])) {
            const xint = (b[0] - a[0]) * (pt[1] - a[1]) / (b[1] - a[1]) + a[0];
            if (pt[0] < xint) inside = !inside;
        }
    }
    return inside;
}

fn pointDist(a: [2]f64, b: [2]f64) f64 {
    const dx = a[0] - b[0];
    const dy = a[1] - b[1];
    return @sqrt(dx * dx + dy * dy);
}

fn loopContains(outer_coords: []const [2]f64, outer_radius: f64, inner_coords: []const [2]f64, inner_radius: f64) bool {
    if (outer_radius > 0) {
        if (outer_coords.len == 0) return false;
        const center = outer_coords[0];
        if (inner_radius > 0) {
            if (inner_coords.len == 0) return false;
            return pointDist(center, inner_coords[0]) + inner_radius < outer_radius;
        }
        if (inner_coords.len == 0) return false;
        for (inner_coords) |p| {
            if (!(pointDist(center, p) < outer_radius)) return false;
        }
        return true;
    }
    if (inner_radius > 0) {
        if (inner_coords.len == 0 or outer_coords.len < 3) return false;
        if (!loopInside(inner_coords, outer_coords)) return false;
        const center = inner_coords[0];
        var edge: usize = 0;
        while (edge < outer_coords.len) : (edge += 1) {
            const a = outer_coords[edge];
            const b = outer_coords[(edge + 1) % outer_coords.len];
            if (!(distPointSeg(center, a, b) > inner_radius)) return false;
        }
        return true;
    }
    return loopInside(inner_coords, outer_coords);
}

fn distPointSeg(p: [2]f64, a: [2]f64, b: [2]f64) f64 {
    const abx = b[0] - a[0];
    const aby = b[1] - a[1];
    const ab2 = abx * abx + aby * aby;
    var t: f64 = 0;
    if (ab2 > 1e-18) {
        t = ((p[0] - a[0]) * abx + (p[1] - a[1]) * aby) / ab2;
        if (t < 0) t = 0;
        if (t > 1) t = 1;
    }
    const qx = a[0] + abx * t;
    const qy = a[1] + aby * t;
    return pointDist(p, .{ qx, qy });
}

fn loopInside(inner: []const [2]f64, outer: []const [2]f64) bool {
    if (inner.len == 0 or outer.len < 3) return false;
    for (inner) |p| {
        if (!pointStrictlyInPoly(p, outer)) return false;
    }
    return true;
}

const EdgeHit = struct {
    t: f64,
    at: usize,
};

fn noteAngle(allocator: std.mem.Allocator, angles: *std.ArrayList(f64), angle: f64) !void {
    for (angles.items) |existing| {
        var delta = angle - existing;
        if (delta > std.math.pi) delta -= 2.0 * std.math.pi;
        if (delta < -std.math.pi) delta += 2.0 * std.math.pi;
        if (@abs(delta) <= 1e-8) return;
    }
    try angles.append(allocator, angle);
}

fn diameterAngles(
    allocator: std.mem.Allocator,
    lines: []const CadSketchLine2D,
    points: []const CadSketchPoint2D,
    center: [2]f64,
    radius: f64,
) ![]f64 {
    var angles: std.ArrayList(f64) = .empty;
    errdefer angles.deinit(allocator);
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const a = sketchPointXY(points, line.start_point_id) orelse continue;
        const b = sketchPointXY(points, line.end_point_id) orelse continue;
        const hits = circleSegmentHits(a, b, center, radius) orelse continue;
        if (distPointSeg(center, hits[0], hits[1]) > 1e-8) continue;
        try noteAngle(allocator, &angles, std.math.atan2(hits[0][1] - center[1], hits[0][0] - center[0]));
        try noteAngle(allocator, &angles, std.math.atan2(hits[1][1] - center[1], hits[1][0] - center[0]));
    }
    std.mem.sort(f64, angles.items, {}, lessF64);
    return angles.toOwnedSlice(allocator);
}

fn circleSegmentHits(a: [2]f64, b: [2]f64, center: [2]f64, radius: f64) ?[2][2]f64 {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const fx = a[0] - center[0];
    const fy = a[1] - center[1];
    const aa = dx * dx + dy * dy;
    if (aa <= 1e-18) return null;
    const bb = 2.0 * (fx * dx + fy * dy);
    const cc = fx * fx + fy * fy - radius * radius;
    const disc = bb * bb - 4.0 * aa * cc;
    if (disc <= 1e-12) return null;
    const root = @sqrt(disc);
    const inv = 1.0 / (2.0 * aa);
    const t0 = (-bb - root) * inv;
    const t1 = (-bb + root) * inv;
    if (t0 < -1e-8 or t0 > 1.0 + 1e-8) return null;
    if (t1 < -1e-8 or t1 > 1.0 + 1e-8) return null;
    if (@abs(t1 - t0) <= 1e-8) return null;
    return .{
        .{ a[0] + t0 * dx, a[1] + t0 * dy },
        .{ a[0] + t1 * dx, a[1] + t1 * dy },
    };
}

const CircleChord = struct {
    a: [2]f64,
    b: [2]f64,
};

const ChordCut = struct {
    area: f64,
    mid: f64,
    sweep: f64,
};

fn chordMid(chord: CircleChord) [2]f64 {
    return .{ (chord.a[0] + chord.b[0]) * 0.5, (chord.a[1] + chord.b[1]) * 0.5 };
}

fn sideOf(a: [2]f64, b: [2]f64, p: [2]f64) f64 {
    return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0]);
}

fn segmentOpposite(
    center: [2]f64,
    radius: f64,
    a: [2]f64,
    b: [2]f64,
    witness: [2]f64,
) ChordCut {
    const a0 = std.math.atan2(a[1] - center[1], a[0] - center[0]);
    const a1 = std.math.atan2(b[1] - center[1], b[0] - center[0]);
    var sweep = a1 - a0;
    if (sweep > std.math.pi) sweep -= 2.0 * std.math.pi;
    if (sweep < -std.math.pi) sweep += 2.0 * std.math.pi;
    const other = if (sweep > 0) sweep - 2.0 * std.math.pi else sweep + 2.0 * std.math.pi;
    const mid_s = a0 + sweep * 0.5;
    const mid_o = a0 + other * 0.5;
    const on_short = [2]f64{
        center[0] + radius * @cos(mid_s),
        center[1] + radius * @sin(mid_s),
    };
    const use_short = sideOf(a, b, on_short) * sideOf(a, b, witness) < 0;
    const chosen = if (use_short) sweep else other;
    const mid = if (use_short) mid_s else mid_o;
    const theta = @abs(chosen);
    return .{
        .area = 0.5 * radius * radius * (theta - @sin(theta)),
        .mid = mid,
        .sweep = theta,
    };
}

fn circleChords(
    allocator: std.mem.Allocator,
    lines: []const CadSketchLine2D,
    points: []const CadSketchPoint2D,
    center: [2]f64,
    radius: f64,
) ![]CircleChord {
    var chords: std.ArrayList(CircleChord) = .empty;
    errdefer chords.deinit(allocator);
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const a = sketchPointXY(points, line.start_point_id) orelse continue;
        const b = sketchPointXY(points, line.end_point_id) orelse continue;
        const hits = circleSegmentHits(a, b, center, radius) orelse continue;
        if (distPointSeg(center, hits[0], hits[1]) <= 1e-8) continue;
        try chords.append(allocator, .{ .a = hits[0], .b = hits[1] });
    }
    return chords.toOwnedSlice(allocator);
}

const ChordOrder = struct {
    chords: []const CircleChord,
    center: [2]f64,
};

fn fartherChord(ctx: ChordOrder, a: usize, b: usize) bool {
    const da = pointDist(chordMid(ctx.chords[a]), ctx.center);
    const db = pointDist(chordMid(ctx.chords[b]), ctx.center);
    return da > db;
}

const DiaHit = struct {
    t: f64,
    foot: [2]f64,
    pos: [2]f64,
    neg: [2]f64,
};

fn lessDiaHit(_: void, a: DiaHit, b: DiaHit) bool {
    return a.t < b.t;
}

fn lineSide(a: [2]f64, b: [2]f64, p: [2]f64) f64 {
    return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0]);
}

fn minorSweep(center: [2]f64, a: [2]f64, b: [2]f64) f64 {
    var sweep = std.math.atan2(b[1] - center[1], b[0] - center[0]) - std.math.atan2(a[1] - center[1], a[0] - center[0]);
    if (sweep > std.math.pi) sweep -= 2.0 * std.math.pi;
    if (sweep < -std.math.pi) sweep += 2.0 * std.math.pi;
    return @abs(sweep);
}

fn sliceArea(center: [2]f64, radius: f64, a: [2]f64, b: [2]f64, foot_a: [2]f64, foot_b: [2]f64) f64 {
    const sweep = minorSweep(center, a, b);
    if (!(sweep > 1e-8 and sweep < std.math.pi - 1e-8)) return 0;
    const seg = 0.5 * radius * radius * (sweep - @sin(sweep));
    const poly = [_][2]f64{ a, b, foot_b, foot_a };
    var sum: f64 = 0;
    for (poly, 0..) |p, i| {
        const q = poly[(i + 1) % poly.len];
        sum += p[0] * q[1] - q[0] * p[1];
    }
    return seg + @abs(sum) * 0.5;
}

fn crossAreas(
    allocator: std.mem.Allocator,
    chords: []const CircleChord,
    center: [2]f64,
    radius: f64,
    dia0: [2]f64,
    dia1: [2]f64,
) !?[]f64 {
    var hits: std.ArrayList(DiaHit) = .empty;
    defer hits.deinit(allocator);
    for (chords) |chord| {
        const foot = segmentCross(dia0, dia1, chord.a, chord.b) orelse continue;
        const sa = lineSide(dia0, dia1, chord.a);
        const sb = lineSide(dia0, dia1, chord.b);
        if (!(sa * sb < 0)) continue;
        const abx = dia1[0] - dia0[0];
        const aby = dia1[1] - dia0[1];
        const ab2 = abx * abx + aby * aby;
        if (!(ab2 > 1e-18)) continue;
        const t = ((foot[0] - dia0[0]) * abx + (foot[1] - dia0[1]) * aby) / ab2;
        try hits.append(allocator, .{
            .t = t,
            .foot = foot,
            .pos = if (sa > 0) chord.a else chord.b,
            .neg = if (sa > 0) chord.b else chord.a,
        });
    }
    if (hits.items.len == 0) return null;
    var i: usize = 0;
    while (i < chords.len) : (i += 1) {
        var j: usize = i + 1;
        while (j < chords.len) : (j += 1) {
            if (segmentCross(chords[i].a, chords[i].b, chords[j].a, chords[j].b) != null) return null;
        }
    }
    std.mem.sort(DiaHit, hits.items, {}, lessDiaHit);
    var areas: std.ArrayList(f64) = .empty;
    errdefer areas.deinit(allocator);
    var idx: usize = 0;
    while (idx <= hits.items.len) : (idx += 1) {
        const a_pos = if (idx == 0) dia0 else hits.items[idx - 1].pos;
        const b_pos = if (idx == hits.items.len) dia1 else hits.items[idx].pos;
        const a_neg = if (idx == 0) dia0 else hits.items[idx - 1].neg;
        const b_neg = if (idx == hits.items.len) dia1 else hits.items[idx].neg;
        const a_foot = if (idx == 0) dia0 else hits.items[idx - 1].foot;
        const b_foot = if (idx == hits.items.len) dia1 else hits.items[idx].foot;
        const upper = sliceArea(center, radius, a_pos, b_pos, a_foot, b_foot);
        const lower = sliceArea(center, radius, a_neg, b_neg, a_foot, b_foot);
        if (!(upper > 1e-8 and lower > 1e-8)) {
            areas.deinit(allocator);
            return null;
        }
        try areas.append(allocator, upper);
        try areas.append(allocator, lower);
    }
    return try areas.toOwnedSlice(allocator);
}

fn crossedPairAreas(
    allocator: std.mem.Allocator,
    left: CircleChord,
    right: CircleChord,
    center: [2]f64,
    radius: f64,
) !?[]f64 {
    const at = segmentCross(left.a, left.b, right.a, right.b) orelse return null;
    var marks = [4]f64{
        std.math.atan2(left.a[1] - center[1], left.a[0] - center[0]),
        std.math.atan2(left.b[1] - center[1], left.b[0] - center[0]),
        std.math.atan2(right.a[1] - center[1], right.a[0] - center[0]),
        std.math.atan2(right.b[1] - center[1], right.b[0] - center[0]),
    };
    std.mem.sort(f64, &marks, {}, lessF64);
    var gap: usize = 0;
    while (gap < 4) : (gap += 1) {
        var sweep = marks[(gap + 1) % 4] - marks[gap];
        if (gap == 3) sweep += 2.0 * std.math.pi;
        if (!(sweep > 1e-8 and sweep < std.math.pi - 1e-8)) return null;
    }
    var areas: std.ArrayList(f64) = .empty;
    errdefer areas.deinit(allocator);
    gap = 0;
    while (gap < 4) : (gap += 1) {
        const a0m = marks[gap];
        var sweep = marks[(gap + 1) % 4] - a0m;
        if (sweep <= 1e-8) sweep += 2.0 * std.math.pi;
        const p0 = [2]f64{ center[0] + radius * @cos(a0m), center[1] + radius * @sin(a0m) };
        const p1 = [2]f64{ center[0] + radius * @cos(a0m + sweep), center[1] + radius * @sin(a0m + sweep) };
        const wedge = 0.5 * radius * radius * (sweep - @sin(sweep));
        const ex = p0[0] - at[0];
        const ey = p0[1] - at[1];
        const fx = p1[0] - at[0];
        const fy = p1[1] - at[1];
        const piece = wedge + 0.5 * @abs(ex * fy - ey * fx);
        if (!(piece > 1e-8)) {
            areas.deinit(allocator);
            return null;
        }
        try areas.append(allocator, piece);
    }
    return try areas.toOwnedSlice(allocator);
}

const GateMark = struct {
    ang: f64,
    kind: u8,
    pt: [2]f64,
};

fn lessGate(_: void, a: GateMark, b: GateMark) bool {
    return a.ang < b.ang;
}

fn lineMeet(ka: u8, kb: u8, pd: [2]f64, feet: []const [2]f64) ?[2]f64 {
    if (ka == kb) return null;
    const lo = if (ka < kb) ka else kb;
    const hi = if (ka < kb) kb else ka;
    if (lo == 0 and hi == 1) return pd;
    if (lo == 1 and hi >= 2) {
        const slot: usize = hi - 2;
        if (slot >= feet.len) return null;
        return feet[slot];
    }
    return null;
}

fn triArea(a: [2]f64, b: [2]f64, c: [2]f64) f64 {
    return @abs(a[0] * (b[1] - c[1]) + b[0] * (c[1] - a[1]) + c[0] * (a[1] - b[1])) * 0.5;
}

fn quadArea(a: [2]f64, b: [2]f64, c: [2]f64, d: [2]f64) f64 {
    const poly = [_][2]f64{ a, b, c, d };
    var sum: f64 = 0;
    for (poly, 0..) |p, i| {
        const q = poly[(i + 1) % poly.len];
        sum += p[0] * q[1] - q[0] * p[1];
    }
    return @abs(sum) * 0.5;
}

fn strictBetween(a: [2]f64, b: [2]f64, p: [2]f64) bool {
    const abx = b[0] - a[0];
    const aby = b[1] - a[1];
    const ab2 = abx * abx + aby * aby;
    if (!(ab2 > 1e-18)) return false;
    const t = ((p[0] - a[0]) * abx + (p[1] - a[1]) * aby) / ab2;
    if (!(t > 1e-8 and t < 1.0 - 1e-8)) return false;
    const dx = p[0] - (a[0] + t * abx);
    const dy = p[1] - (a[1] + t * aby);
    return dx * dx + dy * dy <= 1e-16;
}

fn lineBlocked(from: GateMark, meet: [2]f64, pd: [2]f64, feet: []const [2]f64) bool {
    const lines: u8 = @intCast(2 + feet.len);
    var k: u8 = 0;
    while (k < lines) : (k += 1) {
        if (k == from.kind) continue;
        if (lineMeet(from.kind, k, pd, feet)) |hit| {
            if (strictBetween(from.pt, meet, hit)) return true;
        }
    }
    return false;
}

fn mixedAreas(
    allocator: std.mem.Allocator,
    chords: []const CircleChord,
    center: [2]f64,
    radius: f64,
    dia0: [2]f64,
    dia1: [2]f64,
    ang0: f64,
    ang1: f64,
) !?[]f64 {
    var sides: [4]CircleChord = undefined;
    var feet: [4][2]f64 = undefined;
    var side_n: usize = 0;
    var cross: ?CircleChord = null;
    var cross_n: usize = 0;
    for (chords) |chord| {
        if (segmentCross(dia0, dia1, chord.a, chord.b) == null) {
            if (side_n == sides.len) return null;
            sides[side_n] = chord;
            side_n += 1;
        } else {
            cross_n += 1;
            cross = chord;
        }
    }
    if (side_n == 0 or cross_n != 1) return null;
    const across = cross.?;
    const pd = segmentCross(dia0, dia1, across.a, across.b) orelse return null;
    var s: usize = 0;
    while (s < side_n) : (s += 1) {
        var t: usize = s + 1;
        while (t < side_n) : (t += 1) {
            if (segmentCross(sides[s].a, sides[s].b, sides[t].a, sides[t].b) != null) return null;
        }
        feet[s] = segmentCross(sides[s].a, sides[s].b, across.a, across.b) orelse return null;
    }
    const foot = feet[0..side_n];
    var marks: std.ArrayList(GateMark) = .empty;
    defer marks.deinit(allocator);
    try marks.append(allocator, .{ .ang = ang0, .kind = 0, .pt = dia0 });
    try marks.append(allocator, .{ .ang = ang1, .kind = 0, .pt = dia1 });
    try marks.append(allocator, .{
        .ang = std.math.atan2(across.a[1] - center[1], across.a[0] - center[0]),
        .kind = 1,
        .pt = across.a,
    });
    try marks.append(allocator, .{
        .ang = std.math.atan2(across.b[1] - center[1], across.b[0] - center[0]),
        .kind = 1,
        .pt = across.b,
    });
    s = 0;
    while (s < side_n) : (s += 1) {
        const kind: u8 = @intCast(2 + s);
        try marks.append(allocator, .{
            .ang = std.math.atan2(sides[s].a[1] - center[1], sides[s].a[0] - center[0]),
            .kind = kind,
            .pt = sides[s].a,
        });
        try marks.append(allocator, .{
            .ang = std.math.atan2(sides[s].b[1] - center[1], sides[s].b[0] - center[0]),
            .kind = kind,
            .pt = sides[s].b,
        });
    }
    std.mem.sort(GateMark, marks.items, {}, lessGate);
    const n = marks.items.len;
    var gap: usize = 0;
    while (gap < n) : (gap += 1) {
        var sweep = marks.items[(gap + 1) % n].ang - marks.items[gap].ang;
        if (gap + 1 == n) sweep += 2.0 * std.math.pi;
        if (!(sweep > 1e-8 and sweep < std.math.pi - 1e-8)) return null;
        if (marks.items[gap].kind == marks.items[(gap + 1) % n].kind) return null;
    }
    var areas: std.ArrayList(f64) = .empty;
    errdefer areas.deinit(allocator);
    gap = 0;
    while (gap < n) : (gap += 1) {
        const a = marks.items[gap];
        const b = marks.items[(gap + 1) % n];
        var sweep = b.ang - a.ang;
        if (sweep <= 1e-8) sweep += 2.0 * std.math.pi;
        const seg = 0.5 * radius * radius * (sweep - @sin(sweep));
        const piece = if (lineMeet(a.kind, b.kind, pd, foot)) |meet| blk: {
            if (lineBlocked(a, meet, pd, foot) or lineBlocked(b, meet, pd, foot)) break :blk null;
            break :blk seg + triArea(a.pt, b.pt, meet);
        } else blk: {
            const pa = lineMeet(a.kind, 1, pd, foot) orelse break :blk null;
            const pb = lineMeet(b.kind, 1, pd, foot) orelse break :blk null;
            break :blk seg + quadArea(a.pt, pa, pb, b.pt);
        };
        const area = piece orelse {
            areas.deinit(allocator);
            return null;
        };
        if (!(area > 1e-8)) {
            areas.deinit(allocator);
            return null;
        }
        try areas.append(allocator, area);
    }
    return try areas.toOwnedSlice(allocator);
}

fn chordsInSector(
    allocator: std.mem.Allocator,
    chords: []const CircleChord,
    center: [2]f64,
    dia0: [2]f64,
    dia1: [2]f64,
    start: f64,
    sweep: f64,
) ![]usize {
    var found: std.ArrayList(usize) = .empty;
    errdefer found.deinit(allocator);
    for (chords, 0..) |chord, k| {
        if (segmentCross(dia0, dia1, chord.a, chord.b) != null) continue;
        const at = chordMid(chord);
        const at_ang = std.math.atan2(at[1] - center[1], at[0] - center[0]);
        if (!angleInSweep(start, sweep, at_ang)) continue;
        try found.append(allocator, k);
    }
    var p: usize = 0;
    while (p < found.items.len) : (p += 1) {
        var q: usize = p + 1;
        while (q < found.items.len) : (q += 1) {
            const left = chords[found.items[p]];
            const right = chords[found.items[q]];
            if (segmentCross(left.a, left.b, right.a, right.b) != null) {
                found.deinit(allocator);
                return allocator.alloc(usize, 0);
            }
        }
    }
    return found.toOwnedSlice(allocator);
}

fn angleInSweep(start: f64, sweep: f64, angle: f64) bool {
    var delta = angle - start;
    if (delta < 0) delta += 2.0 * std.math.pi;
    if (delta >= 2.0 * std.math.pi) delta -= 2.0 * std.math.pi;
    return delta > 1e-8 and delta < sweep - 1e-8;
}

fn lessF64(_: void, a: f64, b: f64) bool {
    return a < b;
}

fn segmentCross(a: [2]f64, b: [2]f64, c: [2]f64, d: [2]f64) ?[2]f64 {
    const abx = b[0] - a[0];
    const aby = b[1] - a[1];
    const cdx = d[0] - c[0];
    const cdy = d[1] - c[1];
    const denom = abx * cdy - aby * cdx;
    if (@abs(denom) <= 1e-12) return null;
    const acx = c[0] - a[0];
    const acy = c[1] - a[1];
    const t = (acx * cdy - acy * cdx) / denom;
    const u = (acx * aby - acy * abx) / denom;
    if (t <= 1e-8 or t >= 1.0 - 1e-8) return null;
    if (u <= 1e-8 or u >= 1.0 - 1e-8) return null;
    return .{ a[0] + abx * t, a[1] + aby * t };
}

fn lessEdgeHit(_: void, a: EdgeHit, b: EdgeHit) bool {
    return a.t < b.t;
}

fn appendFaceHalf(
    allocator: std.mem.Allocator,
    halves: *std.ArrayList(FaceHalf),
    verts: []const [2]f64,
    from: usize,
    to: usize,
) !void {
    const a = verts[from];
    const b = verts[to];
    if (pointDist(a, b) <= 1e-9) return;
    const base = halves.items.len;
    try halves.append(allocator, .{
        .from = from,
        .to = to,
        .twin = base + 1,
        .angle = std.math.atan2(b[1] - a[1], b[0] - a[0]),
    });
    try halves.append(allocator, .{
        .from = to,
        .to = from,
        .twin = base,
        .angle = std.math.atan2(a[1] - b[1], a[0] - b[0]),
    });
}

const FaceHalf = struct {
    from: usize,
    to: usize,
    twin: usize,
    angle: f64,
};

const FaceOut = struct {
    half: usize,
    angle: f64,
};

fn lessFaceOut(_: void, a: FaceOut, b: FaceOut) bool {
    return a.angle < b.angle;
}

fn internVertex(allocator: std.mem.Allocator, verts: *std.ArrayList([2]f64), xy: [2]f64) !usize {
    for (verts.items, 0..) |v, i| {
        if (pointDist(v, xy) <= 1e-9) return i;
    }
    try verts.append(allocator, xy);
    return verts.items.len - 1;
}

fn nextFaceHalf(outs: []const FaceOut, twin: usize) usize {
    var at: usize = 0;
    for (outs, 0..) |o, i| {
        if (o.half == twin) {
            at = i;
            break;
        }
    }
    if (outs.len == 0) return twin;
    return outs[if (at == 0) outs.len - 1 else at - 1].half;
}

const ReuleauxFace = struct {
    area: f64,
    pts: [3][2]f64,
};

const ReuleauxParts = struct { faces: [3]ReuleauxFace, n: usize };

fn arcEndsAt(points: []const CadSketchPoint2D, start_id: u32, end_id: u32, id_a: u32, id_b: u32) bool {
    const forward = samePlace(points, start_id, id_a) and samePlace(points, end_id, id_b);
    const back = samePlace(points, start_id, id_b) and samePlace(points, end_id, id_a);
    return forward or back;
}

fn reuleauxOrder(arcs: []const CadSketchArc2D, lines: []const CadSketchLine2D, points: []const CadSketchPoint2D, order: [3]usize) ?ReuleauxFace {
    const ids = [3]u32{
        arcs[order[0]].center_point_id,
        arcs[order[1]].center_point_id,
        arcs[order[2]].center_point_id,
    };
    if (samePlace(points, ids[0], ids[1]) or samePlace(points, ids[0], ids[2]) or samePlace(points, ids[1], ids[2])) return null;
    var k: usize = 0;
    while (k < 3) : (k += 1) {
        const arc = arcs[order[k]];
        if (!arcEndsAt(points, arc.start_point_id, arc.end_point_id, ids[(k + 1) % 3], ids[(k + 2) % 3])) return null;
        if (chordJoins(lines, points, arc.start_point_id, arc.end_point_id)) return null;
        const radii = chordJoins(lines, points, arc.center_point_id, arc.start_point_id) and chordJoins(lines, points, arc.center_point_id, arc.end_point_id);
        if (radii) return null;
        const center = sketchPointXY(points, arc.center_point_id) orelse return null;
        const start = sketchPointXY(points, arc.start_point_id) orelse return null;
        const end = sketchPointXY(points, arc.end_point_id) orelse return null;
        if (@abs(pointDist(center, start) - arc.radius) > 1e-6) return null;
        if (@abs(pointDist(center, end) - arc.radius) > 1e-6) return null;
    }
    const p0 = sketchPointXY(points, ids[0]) orelse return null;
    const p1 = sketchPointXY(points, ids[1]) orelse return null;
    const p2 = sketchPointXY(points, ids[2]) orelse return null;
    const side = pointDist(p0, p1);
    if (@abs(side - pointDist(p0, p2)) > 1e-6 or @abs(side - pointDist(p1, p2)) > 1e-6) return null;
    if (!(side > 1e-8) or @abs(arcs[order[0]].radius - side) > 1e-6) return null;
    const area = 0.5 * (std.math.pi - @sqrt(3.0)) * side * side;
    if (!(area > 1e-8)) return null;
    return .{ .area = area, .pts = .{ p0, p1, p2 } };
}

fn reuleauxParts(arcs: []const CadSketchArc2D, lines: []const CadSketchLine2D, points: []const CadSketchPoint2D) ?ReuleauxParts {
    var partial: [9]usize = undefined;
    var n: usize = 0;
    for (arcs, 0..) |arc, i| {
        if (arc.is_construction != 0) continue;
        if (samePlace(points, arc.start_point_id, arc.end_point_id)) continue;
        if (!(arc.radius > 0) or !std.math.isFinite(arc.radius)) continue;
        if (arcTiedToLines(arc, lines, points)) continue;
        if (n == 9) return null;
        partial[n] = i;
        n += 1;
    }
    if (n == 0) return null;
    var parent: [9]usize = undefined;
    var i: usize = 0;
    while (i < n) : (i += 1) parent[i] = i;
    var a: usize = 0;
    while (a < n) : (a += 1) {
        var b: usize = a + 1;
        while (b < n) : (b += 1) {
            const left = arcs[partial[a]];
            const right = arcs[partial[b]];
            const share = samePlace(points, left.start_point_id, right.start_point_id) or samePlace(points, left.start_point_id, right.end_point_id) or samePlace(points, left.end_point_id, right.start_point_id) or samePlace(points, left.end_point_id, right.end_point_id);
            if (!share) continue;
            var ra = a;
            var guard: usize = 0;
            while (parent[ra] != ra) {
                ra = parent[ra];
                guard += 1;
                if (guard > 9) return null;
            }
            var rb = b;
            guard = 0;
            while (parent[rb] != rb) {
                rb = parent[rb];
                guard += 1;
                if (guard > 9) return null;
            }
            if (ra != rb) parent[rb] = ra;
        }
    }
    var root_id: [9]i32 = @splat(-1);
    var groups: [3][3]usize = undefined;
    var gcount: [3]usize = @splat(0);
    var ng: usize = 0;
    i = 0;
    while (i < n) : (i += 1) {
        var r = i;
        var guard: usize = 0;
        while (parent[r] != r) {
            r = parent[r];
            guard += 1;
            if (guard > 9) return null;
        }
        const g: usize = if (root_id[r] < 0) blk: {
            if (ng == 3) return null;
            root_id[r] = @intCast(ng);
            ng += 1;
            break :blk ng - 1;
        } else @intCast(root_id[r]);
        if (gcount[g] == 3) return null;
        groups[g][gcount[g]] = partial[i];
        gcount[g] += 1;
    }
    const orders = [6][3]usize{
        .{ 0, 1, 2 }, .{ 0, 2, 1 }, .{ 1, 0, 2 }, .{ 1, 2, 0 }, .{ 2, 0, 1 }, .{ 2, 1, 0 },
    };
    var out: ReuleauxParts = .{ .faces = undefined, .n = 0 };
    var g: usize = 0;
    while (g < ng) : (g += 1) {
        if (gcount[g] != 3) continue;
        var matched: ?ReuleauxFace = null;
        for (orders) |ord| {
            const idx = [3]usize{ groups[g][ord[0]], groups[g][ord[1]], groups[g][ord[2]] };
            if (reuleauxOrder(arcs, lines, points, idx)) |face| {
                matched = face;
                break;
            }
        }
        if (out.n == 3) return null;
        const face = matched orelse return null;
        out.faces[out.n] = face;
        out.n += 1;
    }
    if (out.n == 0) return null;
    return out;
}

const LensFace = struct {
    area: f64,
    perimeter: f64,
    pts: [3][2]f64,
};

const LensParts = struct { faces: [6]LensFace, n: usize };

const MinorSlice = struct { area: f64, mid: [2]f64, sweep: f64 };

fn minorSlice(center: [2]f64, radius: f64, a: [2]f64, b: [2]f64) ?MinorSlice {
    if (@abs(pointDist(center, a) - radius) > 1e-6 or @abs(pointDist(center, b) - radius) > 1e-6) return null;
    const a0 = std.math.atan2(a[1] - center[1], a[0] - center[0]);
    var sweep = std.math.atan2(b[1] - center[1], b[0] - center[0]) - a0;
    if (sweep > std.math.pi) sweep -= 2.0 * std.math.pi;
    if (sweep < -std.math.pi) sweep += 2.0 * std.math.pi;
    var minor = @abs(sweep);
    const half_turn = minor > std.math.pi - 1e-8;
    if (half_turn) {
        sweep = std.math.pi;
        minor = std.math.pi;
    }
    if (!(minor > 1e-8 and minor <= std.math.pi)) return null;
    const area = 0.5 * radius * radius * (minor - @sin(minor));
    if (!(area > 1e-8)) return null;
    const mid_ang = a0 + sweep * 0.5;
    return .{
        .area = area,
        .sweep = minor,
        .mid = .{ center[0] + radius * @cos(mid_ang), center[1] + radius * @sin(mid_ang) },
    };
}

fn arcTiedToLines(arc: CadSketchArc2D, lines: []const CadSketchLine2D, points: []const CadSketchPoint2D) bool {
    const start = sketchPointXY(points, arc.start_point_id) orelse return false;
    const end = sketchPointXY(points, arc.end_point_id) orelse return false;
    var start_on = false;
    var end_on = false;
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const pa = sketchPointXY(points, line.start_point_id) orelse continue;
        const pb = sketchPointXY(points, line.end_point_id) orelse continue;
        if (distPointSeg(start, pa, pb) <= 1e-9) start_on = true;
        if (distPointSeg(end, pa, pb) <= 1e-9) end_on = true;
    }
    return start_on and end_on;
}

fn lensOrder(arcs: []const CadSketchArc2D, lines: []const CadSketchLine2D, points: []const CadSketchPoint2D, order: [2]usize) ?LensFace {
    const left = arcs[order[0]];
    const right = arcs[order[1]];
    if (samePlace(points, left.center_point_id, right.center_point_id)) return null;
    if (!arcEndsAt(points, left.start_point_id, left.end_point_id, right.start_point_id, right.end_point_id)) return null;
    if (chordJoins(lines, points, left.start_point_id, left.end_point_id)) return null;
    const left_radii = chordJoins(lines, points, left.center_point_id, left.start_point_id) and chordJoins(lines, points, left.center_point_id, left.end_point_id);
    const right_radii = chordJoins(lines, points, right.center_point_id, right.start_point_id) and chordJoins(lines, points, right.center_point_id, right.end_point_id);
    if (left_radii or right_radii) return null;
    const c0 = sketchPointXY(points, left.center_point_id) orelse return null;
    const c1 = sketchPointXY(points, right.center_point_id) orelse return null;
    const start = sketchPointXY(points, left.start_point_id) orelse return null;
    const end = sketchPointXY(points, left.end_point_id) orelse return null;
    const slice0 = minorSlice(c0, left.radius, start, end) orelse return null;
    const slice1 = minorSlice(c1, right.radius, start, end) orelse return null;
    if (!(lineSide(start, end, slice0.mid) * lineSide(start, end, slice1.mid) < 0)) return null;
    return .{
        .area = slice0.area + slice1.area,
        .perimeter = left.radius * slice0.sweep + right.radius * slice1.sweep,
        .pts = .{ start, end, slice0.mid },
    };
}

fn lensParts(arcs: []const CadSketchArc2D, lines: []const CadSketchLine2D, points: []const CadSketchPoint2D) ?LensParts {
    var partial: [12]usize = undefined;
    var n: usize = 0;
    for (arcs, 0..) |arc, i| {
        if (arc.is_construction != 0) continue;
        if (samePlace(points, arc.start_point_id, arc.end_point_id)) continue;
        if (!(arc.radius > 0) or !std.math.isFinite(arc.radius)) continue;
        if (arcTiedToLines(arc, lines, points)) continue;
        if (n == 12) return null;
        partial[n] = i;
        n += 1;
    }
    if (n == 0) return null;
    var parent: [12]usize = undefined;
    var i: usize = 0;
    while (i < n) : (i += 1) parent[i] = i;
    var a: usize = 0;
    while (a < n) : (a += 1) {
        var b: usize = a + 1;
        while (b < n) : (b += 1) {
            const left = arcs[partial[a]];
            const right = arcs[partial[b]];
            const share = samePlace(points, left.start_point_id, right.start_point_id) or samePlace(points, left.start_point_id, right.end_point_id) or samePlace(points, left.end_point_id, right.start_point_id) or samePlace(points, left.end_point_id, right.end_point_id);
            if (!share) continue;
            var ra = a;
            var guard: usize = 0;
            while (parent[ra] != ra) {
                ra = parent[ra];
                guard += 1;
                if (guard > 12) return null;
            }
            var rb = b;
            guard = 0;
            while (parent[rb] != rb) {
                rb = parent[rb];
                guard += 1;
                if (guard > 12) return null;
            }
            if (ra != rb) parent[rb] = ra;
        }
    }
    var root_id: [12]i32 = @splat(-1);
    var groups: [4][12]usize = undefined;
    var gcount: [4]usize = @splat(0);
    var ng: usize = 0;
    i = 0;
    while (i < n) : (i += 1) {
        var r = i;
        var guard: usize = 0;
        while (parent[r] != r) {
            r = parent[r];
            guard += 1;
            if (guard > 12) return null;
        }
        const g: usize = if (root_id[r] < 0) blk: {
            if (ng == 4) return null;
            root_id[r] = @intCast(ng);
            ng += 1;
            break :blk ng - 1;
        } else @intCast(root_id[r]);
        if (gcount[g] == 12) return null;
        groups[g][gcount[g]] = partial[i];
        gcount[g] += 1;
    }
    var out: LensParts = .{ .faces = undefined, .n = 0 };
    var g: usize = 0;
    while (g < ng) : (g += 1) {
        if (gcount[g] == 12) {
            const ids = groups[g];
            const last_split = [3][4]usize{
                .{ 0, 1, 2, 3 },
                .{ 0, 2, 1, 3 },
                .{ 0, 3, 1, 2 },
            };
            var matched: [6]LensFace = undefined;
            var hits: usize = 0;
            var partner: usize = 1;
            while (partner < 12) : (partner += 1) {
                const face0 = lensOrder(arcs, lines, points, .{ ids[0], ids[partner] }) orelse continue;
                var rest10: [10]usize = undefined;
                var n10: usize = 0;
                var other: usize = 1;
                while (other < 12) : (other += 1) {
                    if (other == partner) continue;
                    rest10[n10] = other;
                    n10 += 1;
                }
                if (n10 != 10) continue;
                var second: usize = 1;
                while (second < 10) : (second += 1) {
                    const face1 = lensOrder(arcs, lines, points, .{ ids[rest10[0]], ids[rest10[second]] }) orelse continue;
                    var rest8: [8]usize = undefined;
                    var n8: usize = 0;
                    var mid: usize = 1;
                    while (mid < 10) : (mid += 1) {
                        if (mid == second) continue;
                        rest8[n8] = rest10[mid];
                        n8 += 1;
                    }
                    if (n8 != 8) continue;
                    var third: usize = 1;
                    while (third < 8) : (third += 1) {
                        const face2 = lensOrder(arcs, lines, points, .{ ids[rest8[0]], ids[rest8[third]] }) orelse continue;
                        var rest6: [6]usize = undefined;
                        var n6: usize = 0;
                        var late: usize = 1;
                        while (late < 8) : (late += 1) {
                            if (late == third) continue;
                            rest6[n6] = rest8[late];
                            n6 += 1;
                        }
                        if (n6 != 6) continue;
                        var fourth: usize = 1;
                        while (fourth < 6) : (fourth += 1) {
                            const face3 = lensOrder(arcs, lines, points, .{ ids[rest6[0]], ids[rest6[fourth]] }) orelse continue;
                            var rest4: [4]usize = undefined;
                            var n4: usize = 0;
                            var tail: usize = 1;
                            while (tail < 6) : (tail += 1) {
                                if (tail == fourth) continue;
                                rest4[n4] = rest6[tail];
                                n4 += 1;
                            }
                            if (n4 != 4) continue;
                            for (last_split) |ord| {
                                const face4 = lensOrder(arcs, lines, points, .{ ids[rest4[ord[0]]], ids[rest4[ord[1]]] }) orelse continue;
                                const face5 = lensOrder(arcs, lines, points, .{ ids[rest4[ord[2]]], ids[rest4[ord[3]]] }) orelse continue;
                                if (hits == 1) {
                                    hits = 2;
                                    break;
                                }
                                matched[0] = face0;
                                matched[1] = face1;
                                matched[2] = face2;
                                matched[3] = face3;
                                matched[4] = face4;
                                matched[5] = face5;
                                hits = 1;
                            }
                            if (hits == 2) break;
                        }
                        if (hits == 2) break;
                    }
                    if (hits == 2) break;
                }
                if (hits == 2) break;
            }
            if (hits == 1) {
                var slot: usize = 0;
                while (slot < 6) : (slot += 1) {
                    if (out.n == 6) return null;
                    out.faces[out.n] = matched[slot];
                    out.n += 1;
                }
            }
            continue;
        }
        if (gcount[g] == 10) {
            const ids = groups[g];
            const last_split = [3][4]usize{
                .{ 0, 1, 2, 3 },
                .{ 0, 2, 1, 3 },
                .{ 0, 3, 1, 2 },
            };
            var matched: [5]LensFace = undefined;
            var hits: usize = 0;
            var partner: usize = 1;
            while (partner < 10) : (partner += 1) {
                const face0 = lensOrder(arcs, lines, points, .{ ids[0], ids[partner] }) orelse continue;
                var rest8: [8]usize = undefined;
                var n8: usize = 0;
                var other: usize = 1;
                while (other < 10) : (other += 1) {
                    if (other == partner) continue;
                    rest8[n8] = other;
                    n8 += 1;
                }
                if (n8 != 8) continue;
                var second: usize = 1;
                while (second < 8) : (second += 1) {
                    const face1 = lensOrder(arcs, lines, points, .{ ids[rest8[0]], ids[rest8[second]] }) orelse continue;
                    var rest6: [6]usize = undefined;
                    var n6: usize = 0;
                    var mid: usize = 1;
                    while (mid < 8) : (mid += 1) {
                        if (mid == second) continue;
                        rest6[n6] = rest8[mid];
                        n6 += 1;
                    }
                    if (n6 != 6) continue;
                    var third: usize = 1;
                    while (third < 6) : (third += 1) {
                        const face2 = lensOrder(arcs, lines, points, .{ ids[rest6[0]], ids[rest6[third]] }) orelse continue;
                        var rest4: [4]usize = undefined;
                        var n4: usize = 0;
                        var tail: usize = 1;
                        while (tail < 6) : (tail += 1) {
                            if (tail == third) continue;
                            rest4[n4] = rest6[tail];
                            n4 += 1;
                        }
                        if (n4 != 4) continue;
                        for (last_split) |ord| {
                            const face3 = lensOrder(arcs, lines, points, .{ ids[rest4[ord[0]]], ids[rest4[ord[1]]] }) orelse continue;
                            const face4 = lensOrder(arcs, lines, points, .{ ids[rest4[ord[2]]], ids[rest4[ord[3]]] }) orelse continue;
                            if (hits == 1) {
                                hits = 2;
                                break;
                            }
                            matched[0] = face0;
                            matched[1] = face1;
                            matched[2] = face2;
                            matched[3] = face3;
                            matched[4] = face4;
                            hits = 1;
                        }
                        if (hits == 2) break;
                    }
                    if (hits == 2) break;
                }
                if (hits == 2) break;
            }
            if (hits == 1) {
                var slot: usize = 0;
                while (slot < 5) : (slot += 1) {
                    if (out.n == 6) return null;
                    out.faces[out.n] = matched[slot];
                    out.n += 1;
                }
            }
            continue;
        }
        if (gcount[g] == 8) {
            const ids = groups[g];
            const tail_split = [3][4]usize{
                .{ 0, 1, 2, 3 },
                .{ 0, 2, 1, 3 },
                .{ 0, 3, 1, 2 },
            };
            var matched: [4]LensFace = undefined;
            var hits: usize = 0;
            var partner: usize = 1;
            while (partner < 8) : (partner += 1) {
                const face0 = lensOrder(arcs, lines, points, .{ ids[0], ids[partner] }) orelse continue;
                var rest6: [6]usize = undefined;
                var n6: usize = 0;
                var other: usize = 1;
                while (other < 8) : (other += 1) {
                    if (other == partner) continue;
                    rest6[n6] = other;
                    n6 += 1;
                }
                if (n6 != 6) continue;
                var second: usize = 1;
                while (second < 6) : (second += 1) {
                    const face1 = lensOrder(arcs, lines, points, .{ ids[rest6[0]], ids[rest6[second]] }) orelse continue;
                    var rest4: [4]usize = undefined;
                    var n4: usize = 0;
                    var tail: usize = 1;
                    while (tail < 6) : (tail += 1) {
                        if (tail == second) continue;
                        rest4[n4] = rest6[tail];
                        n4 += 1;
                    }
                    if (n4 != 4) continue;
                    for (tail_split) |ord| {
                        const face2 = lensOrder(arcs, lines, points, .{ ids[rest4[ord[0]]], ids[rest4[ord[1]]] }) orelse continue;
                        const face3 = lensOrder(arcs, lines, points, .{ ids[rest4[ord[2]]], ids[rest4[ord[3]]] }) orelse continue;
                        if (hits == 1) {
                            hits = 2;
                            break;
                        }
                        matched[0] = face0;
                        matched[1] = face1;
                        matched[2] = face2;
                        matched[3] = face3;
                        hits = 1;
                    }
                    if (hits == 2) break;
                }
                if (hits == 2) break;
            }
            if (hits == 1) {
                var slot: usize = 0;
                while (slot < 4) : (slot += 1) {
                    if (out.n == 6) return null;
                    out.faces[out.n] = matched[slot];
                    out.n += 1;
                }
            }
            continue;
        }
        if (gcount[g] == 6) {
            const ids = groups[g];
            const rest_split = [3][4]usize{
                .{ 0, 1, 2, 3 },
                .{ 0, 2, 1, 3 },
                .{ 0, 3, 1, 2 },
            };
            var matched: [3]LensFace = undefined;
            var hits: usize = 0;
            var partner: usize = 1;
            while (partner < 6) : (partner += 1) {
                const face0 = lensOrder(arcs, lines, points, .{ ids[0], ids[partner] }) orelse continue;
                var rest: [4]usize = undefined;
                var nrest: usize = 0;
                var other: usize = 1;
                while (other < 6) : (other += 1) {
                    if (other == partner) continue;
                    rest[nrest] = other;
                    nrest += 1;
                }
                for (rest_split) |ord| {
                    const face1 = lensOrder(arcs, lines, points, .{ ids[rest[ord[0]]], ids[rest[ord[1]]] }) orelse continue;
                    const face2 = lensOrder(arcs, lines, points, .{ ids[rest[ord[2]]], ids[rest[ord[3]]] }) orelse continue;
                    if (hits == 1) {
                        hits = 2;
                        break;
                    }
                    matched[0] = face0;
                    matched[1] = face1;
                    matched[2] = face2;
                    hits = 1;
                }
                if (hits == 2) break;
            }
            if (hits == 1) {
                var slot: usize = 0;
                while (slot < 3) : (slot += 1) {
                    if (out.n == 6) return null;
                    out.faces[out.n] = matched[slot];
                    out.n += 1;
                }
            }
            continue;
        }
        if (gcount[g] == 4) {
            const ids = groups[g];
            const split = [3][4]usize{
                .{ 0, 1, 2, 3 },
                .{ 0, 2, 1, 3 },
                .{ 0, 3, 1, 2 },
            };
            var matched: [2]LensFace = undefined;
            var hits: usize = 0;
            for (split) |ord| {
                const face0 = lensOrder(arcs, lines, points, .{ ids[ord[0]], ids[ord[1]] }) orelse continue;
                const face1 = lensOrder(arcs, lines, points, .{ ids[ord[2]], ids[ord[3]] }) orelse continue;
                if (hits == 1) {
                    hits = 2;
                    break;
                }
                matched[0] = face0;
                matched[1] = face1;
                hits = 1;
            }
            if (hits == 1) {
                if (out.n == 6) return null;
                out.faces[out.n] = matched[0];
                out.n += 1;
                if (out.n == 6) return null;
                out.faces[out.n] = matched[1];
                out.n += 1;
            }
            continue;
        }
        if (gcount[g] != 2) continue;
        if (out.n == 6) return null;
        const face = lensOrder(arcs, lines, points, .{ groups[g][0], groups[g][1] }) orelse return null;
        out.faces[out.n] = face;
        out.n += 1;
    }
    if (out.n == 0) return null;
    return out;
}

fn arcLoopTriple(arcs: []const CadSketchArc2D, lines: []const CadSketchLine2D, points: []const CadSketchPoint2D) ?ArcLoopFace {
    var found: [3]usize = undefined;
    var n: usize = 0;
    for (arcs, 0..) |arc, i| {
        if (arc.is_construction != 0) continue;
        if (samePlace(points, arc.start_point_id, arc.end_point_id)) continue;
        if (!(arc.radius > 0) or !std.math.isFinite(arc.radius)) continue;
        if (chordJoins(lines, points, arc.start_point_id, arc.end_point_id)) continue;
        const radii = chordJoins(lines, points, arc.center_point_id, arc.start_point_id) and chordJoins(lines, points, arc.center_point_id, arc.end_point_id);
        if (radii) continue;
        if (n == 3) return null;
        found[n] = i;
        n += 1;
    }
    if (n != 3) return null;
    var verts: [32][2]f64 = undefined;
    var nv: usize = 0;
    var adj: [32][8]usize = undefined;
    var deg: [32]u8 = @splat(0);
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const pa = sketchPointXY(points, line.start_point_id) orelse continue;
        const pb = sketchPointXY(points, line.end_point_id) orelse continue;
        const ia = blk: {
            for (verts[0..nv], 0..) |v, k| if (pointDist(v, pa) <= 1e-9) break :blk k;
            if (nv == verts.len) return null;
            verts[nv] = pa;
            nv += 1;
            break :blk nv - 1;
        };
        const ib = blk: {
            for (verts[0..nv], 0..) |v, k| if (pointDist(v, pb) <= 1e-9) break :blk k;
            if (nv == verts.len) return null;
            verts[nv] = pb;
            nv += 1;
            break :blk nv - 1;
        };
        if (ia == ib or deg[ia] == 8 or deg[ib] == 8) continue;
        adj[ia][deg[ia]] = ib;
        deg[ia] += 1;
        adj[ib][deg[ib]] = ia;
        deg[ib] += 1;
    }
    const locate = struct {
        fn at(verts_in: []const [2]f64, p: [2]f64) ?usize {
            for (verts_in, 0..) |v, k| if (pointDist(v, p) <= 1e-9) return k;
            return null;
        }
    }.at;
    var ends: [3][2]usize = undefined;
    var slices: [3]MinorSlice = undefined;
    var rad: [3]f64 = undefined;
    var k: usize = 0;
    while (k < 3) : (k += 1) {
        const arc = arcs[found[k]];
        const start = sketchPointXY(points, arc.start_point_id) orelse return null;
        const end = sketchPointXY(points, arc.end_point_id) orelse return null;
        const center = sketchPointXY(points, arc.center_point_id) orelse return null;
        ends[k][0] = locate(verts[0..nv], start) orelse return null;
        ends[k][1] = locate(verts[0..nv], end) orelse return null;
        slices[k] = minorSlice(center, arc.radius, start, end) orelse return null;
        rad[k] = arc.radius;
    }
    const orders = [6][3]usize{
        .{ 0, 1, 2 }, .{ 0, 2, 1 }, .{ 1, 0, 2 }, .{ 1, 2, 0 }, .{ 2, 0, 1 }, .{ 2, 1, 0 },
    };
    var bits: u8 = 0;
    while (bits < 8) : (bits += 1) {
        for (orders) |order| {
            var ss: [3]usize = undefined;
            var tt: [3]usize = undefined;
            var step: usize = 0;
            while (step < 3) : (step += 1) {
                const slot = order[step];
                const flip = (bits & (@as(u8, 1) << @intCast(step))) != 0;
                ss[step] = ends[slot][if (flip) 1 else 0];
                tt[step] = ends[slot][if (flip) 0 else 1];
            }
            var used: [32]bool = @splat(false);
            used[ss[0]] = true;
            used[tt[0]] = true;
            var poly: [64][2]f64 = undefined;
            var pn: usize = 0;
            poly[pn] = verts[ss[0]];
            pn += 1;
            poly[pn] = verts[tt[0]];
            pn += 1;
            var perim = slices[0].sweep * rad[0] + slices[1].sweep * rad[1] + slices[2].sweep * rad[2];
            var failed = false;
            var leg: usize = 0;
            while (leg < 3) : (leg += 1) {
                const from = tt[leg];
                const to = if (leg + 1 < 3) ss[leg + 1] else ss[0];
                var block = used;
                var e: usize = 0;
                while (e < 3) : (e += 1) {
                    if (ends[e][0] != from and ends[e][0] != to) block[ends[e][0]] = true;
                    if (ends[e][1] != from and ends[e][1] != to) block[ends[e][1]] = true;
                }
                var path: [32]usize = undefined;
                const npath = lineWalk(&adj, &deg, from, to, &block, &path) orelse {
                    failed = true;
                    break;
                };
                var p: usize = 1;
                while (p < npath) : (p += 1) {
                    const last = leg == 2 and p + 1 == npath;
                    if (used[path[p]] and !last) {
                        failed = true;
                        break;
                    }
                    perim += pointDist(verts[path[p - 1]], verts[path[p]]);
                    if (last) break;
                    if (pn == poly.len) return null;
                    poly[pn] = verts[path[p]];
                    pn += 1;
                    used[path[p]] = true;
                }
                if (failed) break;
                if (leg + 1 < 3) {
                    if (pn == poly.len) return null;
                    poly[pn] = verts[tt[leg + 1]];
                    pn += 1;
                    used[tt[leg + 1]] = true;
                }
            }
            if (failed or pn < 3) continue;
            var sum: f64 = 0;
            step = 0;
            while (step < pn) : (step += 1) {
                const p = poly[step];
                const q = poly[(step + 1) % pn];
                sum += p[0] * q[1] - q[0] * p[1];
            }
            const base = @abs(sum) * 0.5;
            const bump0 = segmentBump(verts[ends[0][0]], verts[ends[0][1]], slices[0], poly[0..pn]);
            const bump1 = segmentBump(verts[ends[1][0]], verts[ends[1][1]], slices[1], poly[0..pn]);
            const bump2 = segmentBump(verts[ends[2][0]], verts[ends[2][1]], slices[2], poly[0..pn]);
            if (bump0 == null or bump1 == null or bump2 == null) continue;
            const area = base + bump0.? + bump1.? + bump2.?;
            if (!(area > 1e-8)) continue;
            return .{
                .area = area,
                .perimeter = perim,
                .pts = .{ verts[ends[0][0]], verts[ends[0][1]], slices[0].mid },
            };
        }
    }
    return null;
}

fn arcLoopQuad(arcs: []const CadSketchArc2D, lines: []const CadSketchLine2D, points: []const CadSketchPoint2D) ?ArcLoopFace {
    var found: [4]usize = undefined;
    var n: usize = 0;
    for (arcs, 0..) |arc, i| {
        if (arc.is_construction != 0) continue;
        if (samePlace(points, arc.start_point_id, arc.end_point_id)) continue;
        if (!(arc.radius > 0) or !std.math.isFinite(arc.radius)) continue;
        if (chordJoins(lines, points, arc.start_point_id, arc.end_point_id)) continue;
        const radii = chordJoins(lines, points, arc.center_point_id, arc.start_point_id) and chordJoins(lines, points, arc.center_point_id, arc.end_point_id);
        if (radii) continue;
        if (n == 4) return null;
        found[n] = i;
        n += 1;
    }
    if (n != 4) return null;
    var verts: [32][2]f64 = undefined;
    var nv: usize = 0;
    var adj: [32][8]usize = undefined;
    var deg: [32]u8 = @splat(0);
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const pa = sketchPointXY(points, line.start_point_id) orelse continue;
        const pb = sketchPointXY(points, line.end_point_id) orelse continue;
        const ia = blk: {
            for (verts[0..nv], 0..) |v, k| if (pointDist(v, pa) <= 1e-9) break :blk k;
            if (nv == verts.len) return null;
            verts[nv] = pa;
            nv += 1;
            break :blk nv - 1;
        };
        const ib = blk: {
            for (verts[0..nv], 0..) |v, k| if (pointDist(v, pb) <= 1e-9) break :blk k;
            if (nv == verts.len) return null;
            verts[nv] = pb;
            nv += 1;
            break :blk nv - 1;
        };
        if (ia == ib or deg[ia] == 8 or deg[ib] == 8) continue;
        adj[ia][deg[ia]] = ib;
        deg[ia] += 1;
        adj[ib][deg[ib]] = ia;
        deg[ib] += 1;
    }
    const locate = struct {
        fn at(verts_in: []const [2]f64, p: [2]f64) ?usize {
            for (verts_in, 0..) |v, k| if (pointDist(v, p) <= 1e-9) return k;
            return null;
        }
    }.at;
    var ends: [4][2]usize = undefined;
    var slices: [4]MinorSlice = undefined;
    var rad: [4]f64 = undefined;
    var k: usize = 0;
    while (k < 4) : (k += 1) {
        const arc = arcs[found[k]];
        const start = sketchPointXY(points, arc.start_point_id) orelse return null;
        const end = sketchPointXY(points, arc.end_point_id) orelse return null;
        const center = sketchPointXY(points, arc.center_point_id) orelse return null;
        ends[k][0] = locate(verts[0..nv], start) orelse return null;
        ends[k][1] = locate(verts[0..nv], end) orelse return null;
        slices[k] = minorSlice(center, arc.radius, start, end) orelse return null;
        rad[k] = arc.radius;
    }
    var a: usize = 0;
    while (a < 4) : (a += 1) {
        var b: usize = 0;
        while (b < 4) : (b += 1) {
            if (b == a) continue;
            var c: usize = 0;
            while (c < 4) : (c += 1) {
                if (c == a or c == b) continue;
                var d: usize = 0;
                while (d < 4) : (d += 1) {
                    if (d == a or d == b or d == c) continue;
                    const order = [4]usize{ a, b, c, d };
                    var bits: u8 = 0;
                    while (bits < 16) : (bits += 1) {
                        var ss: [4]usize = undefined;
                        var tt: [4]usize = undefined;
                        var step: usize = 0;
                        while (step < 4) : (step += 1) {
                            const slot = order[step];
                            const flip = (bits & (@as(u8, 1) << @intCast(step))) != 0;
                            ss[step] = ends[slot][if (flip) 1 else 0];
                            tt[step] = ends[slot][if (flip) 0 else 1];
                        }
                        var used: [32]bool = @splat(false);
                        used[ss[0]] = true;
                        used[tt[0]] = true;
                        var poly: [64][2]f64 = undefined;
                        var pn: usize = 0;
                        poly[pn] = verts[ss[0]];
                        pn += 1;
                        poly[pn] = verts[tt[0]];
                        pn += 1;
                        var perim: f64 = 0;
                        step = 0;
                        while (step < 4) : (step += 1) perim += slices[step].sweep * rad[step];
                        var failed = false;
                        var leg: usize = 0;
                        while (leg < 4) : (leg += 1) {
                            const from = tt[leg];
                            const to = if (leg + 1 < 4) ss[leg + 1] else ss[0];
                            var block = used;
                            var e: usize = 0;
                            while (e < 4) : (e += 1) {
                                if (ends[e][0] != from and ends[e][0] != to) block[ends[e][0]] = true;
                                if (ends[e][1] != from and ends[e][1] != to) block[ends[e][1]] = true;
                            }
                            var path: [32]usize = undefined;
                            const npath = lineWalk(&adj, &deg, from, to, &block, &path) orelse {
                                failed = true;
                                break;
                            };
                            var p: usize = 1;
                            while (p < npath) : (p += 1) {
                                const last = leg == 3 and p + 1 == npath;
                                if (used[path[p]] and !last) {
                                    failed = true;
                                    break;
                                }
                                perim += pointDist(verts[path[p - 1]], verts[path[p]]);
                                if (last) break;
                                if (pn == poly.len) return null;
                                poly[pn] = verts[path[p]];
                                pn += 1;
                                used[path[p]] = true;
                            }
                            if (failed) break;
                            if (leg + 1 < 4) {
                                if (pn == poly.len) return null;
                                poly[pn] = verts[tt[leg + 1]];
                                pn += 1;
                                used[tt[leg + 1]] = true;
                            }
                        }
                        if (failed or pn < 3) continue;
                        var sum: f64 = 0;
                        step = 0;
                        while (step < pn) : (step += 1) {
                            const p = poly[step];
                            const q = poly[(step + 1) % pn];
                            sum += p[0] * q[1] - q[0] * p[1];
                        }
                        const base = @abs(sum) * 0.5;
                        var bump_sum: f64 = 0;
                        var bump_ok = true;
                        step = 0;
                        while (step < 4) : (step += 1) {
                            const bump = segmentBump(verts[ends[step][0]], verts[ends[step][1]], slices[step], poly[0..pn]) orelse {
                                bump_ok = false;
                                break;
                            };
                            bump_sum += bump;
                        }
                        if (!bump_ok) continue;
                        const area = base + bump_sum;
                        if (!(area > 1e-8)) continue;
                        return .{
                            .area = area,
                            .perimeter = perim,
                            .pts = .{ verts[ends[0][0]], verts[ends[0][1]], slices[0].mid },
                        };
                    }
                }
            }
        }
    }
    return null;
}

const ArcLoopSplit = struct { faces: [8]ArcLoopFace, n: usize };

fn arcLoopSplit(arcs: []const CadSketchArc2D, lines: []const CadSketchLine2D, points: []const CadSketchPoint2D) ?ArcLoopSplit {
    var found: [14]usize = undefined;
    var nopen: usize = 0;
    for (arcs, 0..) |arc, i| {
        if (arc.is_construction != 0) continue;
        if (samePlace(points, arc.start_point_id, arc.end_point_id)) continue;
        if (!(arc.radius > 0) or !std.math.isFinite(arc.radius)) continue;
        if (chordJoins(lines, points, arc.start_point_id, arc.end_point_id)) continue;
        const radii = chordJoins(lines, points, arc.center_point_id, arc.start_point_id) and chordJoins(lines, points, arc.center_point_id, arc.end_point_id);
        if (radii) continue;
        if (nopen == 14) return null;
        found[nopen] = i;
        nopen += 1;
    }
    if (nopen < 2) return null;
    var verts: [32][2]f64 = undefined;
    var nv: usize = 0;
    var parent: [32]usize = undefined;
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const pa = sketchPointXY(points, line.start_point_id) orelse continue;
        const pb = sketchPointXY(points, line.end_point_id) orelse continue;
        const ia = blk: {
            for (verts[0..nv], 0..) |v, k| if (pointDist(v, pa) <= 1e-9) break :blk k;
            if (nv == verts.len) return null;
            verts[nv] = pa;
            parent[nv] = nv;
            nv += 1;
            break :blk nv - 1;
        };
        const ib = blk: {
            for (verts[0..nv], 0..) |v, k| if (pointDist(v, pb) <= 1e-9) break :blk k;
            if (nv == verts.len) return null;
            verts[nv] = pb;
            parent[nv] = nv;
            nv += 1;
            break :blk nv - 1;
        };
        if (ia == ib) continue;
        var ra = ia;
        var guard: usize = 0;
        while (parent[ra] != ra) {
            ra = parent[ra];
            guard += 1;
            if (guard > 32) return null;
        }
        var rb = ib;
        guard = 0;
        while (parent[rb] != rb) {
            rb = parent[rb];
            guard += 1;
            if (guard > 32) return null;
        }
        if (ra != rb) parent[rb] = ra;
    }
    const locate = struct {
        fn at(verts_in: []const [2]f64, p: [2]f64) ?usize {
            for (verts_in, 0..) |v, k| if (pointDist(v, p) <= 1e-9) return k;
            return null;
        }
    }.at;
    const rootOf = struct {
        fn at(parent_in: *const [32]usize, start: usize) usize {
            var v = start;
            var guard: usize = 0;
            while (parent_in[v] != v) {
                v = parent_in[v];
                guard += 1;
                if (guard > 32) return start;
            }
            return v;
        }
    }.at;
    var attached: [8]usize = undefined;
    var na: usize = 0;
    var k: usize = 0;
    while (k < nopen) : (k += 1) {
        const arc = arcs[found[k]];
        const start = sketchPointXY(points, arc.start_point_id) orelse continue;
        const end = sketchPointXY(points, arc.end_point_id) orelse continue;
        const svi = locate(verts[0..nv], start) orelse continue;
        const evi = locate(verts[0..nv], end) orelse continue;
        const ra = rootOf(&parent, svi);
        const rb = rootOf(&parent, evi);
        if (ra != rb) parent[rb] = ra;
        if (na == 8) return null;
        attached[na] = k;
        na += 1;
    }
    if (na < 2) return null;
    var root_id: [32]i32 = @splat(-1);
    var groups: [8][8]usize = undefined;
    var gcount: [8]usize = @splat(0);
    var ng: usize = 0;
    k = 0;
    while (k < na) : (k += 1) {
        const slot = attached[k];
        const arc = arcs[found[slot]];
        const start = sketchPointXY(points, arc.start_point_id) orelse return null;
        const vi = locate(verts[0..nv], start) orelse return null;
        const root = rootOf(&parent, vi);
        const g: usize = if (root_id[root] < 0) blk: {
            if (ng == 8) return null;
            root_id[root] = @intCast(ng);
            ng += 1;
            break :blk ng - 1;
        } else @intCast(root_id[root]);
        if (gcount[g] == 8) return null;
        groups[g][gcount[g]] = found[slot];
        gcount[g] += 1;
    }
    if (ng < 2 and nopen == na) return null;
    var out: ArcLoopSplit = .{ .faces = undefined, .n = 0 };
    var g: usize = 0;
    while (g < ng) : (g += 1) {
        var subset: [8]CadSketchArc2D = undefined;
        var s: usize = 0;
        while (s < gcount[g]) : (s += 1) subset[s] = arcs[groups[g][s]];
        const count = gcount[g];
        const face: ?ArcLoopFace = switch (count) {
            1 => arcLoopFace(subset[0..count], lines, points),
            2 => arcLoopPair(subset[0..count], lines, points),
            3 => arcLoopTriple(subset[0..count], lines, points),
            4 => arcLoopQuad(subset[0..count], lines, points),
            5...8 => arcLoopSpan(subset[0..count], lines, points),
            else => null,
        };
        const closed = face orelse return null;
        if (out.n == 8) return null;
        out.faces[out.n] = closed;
        out.n += 1;
    }
    if (out.n == 0) return null;
    return out;
}

fn arcLoopSpan(arcs: []const CadSketchArc2D, lines: []const CadSketchLine2D, points: []const CadSketchPoint2D) ?ArcLoopFace {
    var found: [8]usize = undefined;
    var n: usize = 0;
    for (arcs, 0..) |arc, i| {
        if (arc.is_construction != 0) continue;
        if (samePlace(points, arc.start_point_id, arc.end_point_id)) continue;
        if (!(arc.radius > 0) or !std.math.isFinite(arc.radius)) continue;
        if (chordJoins(lines, points, arc.start_point_id, arc.end_point_id)) continue;
        const radii = chordJoins(lines, points, arc.center_point_id, arc.start_point_id) and chordJoins(lines, points, arc.center_point_id, arc.end_point_id);
        if (radii) continue;
        if (n == 8) return null;
        found[n] = i;
        n += 1;
    }
    if (n < 5 or n > 8) return null;
    var verts: [32][2]f64 = undefined;
    var nv: usize = 0;
    var adj: [32][8]usize = undefined;
    var deg: [32]u8 = @splat(0);
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const pa = sketchPointXY(points, line.start_point_id) orelse continue;
        const pb = sketchPointXY(points, line.end_point_id) orelse continue;
        const ia = blk: {
            for (verts[0..nv], 0..) |v, k| if (pointDist(v, pa) <= 1e-9) break :blk k;
            if (nv == verts.len) return null;
            verts[nv] = pa;
            nv += 1;
            break :blk nv - 1;
        };
        const ib = blk: {
            for (verts[0..nv], 0..) |v, k| if (pointDist(v, pb) <= 1e-9) break :blk k;
            if (nv == verts.len) return null;
            verts[nv] = pb;
            nv += 1;
            break :blk nv - 1;
        };
        if (ia == ib or deg[ia] == 8 or deg[ib] == 8) continue;
        adj[ia][deg[ia]] = ib;
        deg[ia] += 1;
        adj[ib][deg[ib]] = ia;
        deg[ib] += 1;
    }
    const locate = struct {
        fn at(verts_in: []const [2]f64, p: [2]f64) ?usize {
            for (verts_in, 0..) |v, k| if (pointDist(v, p) <= 1e-9) return k;
            return null;
        }
    }.at;
    var ends: [8][2]usize = undefined;
    var slices: [8]MinorSlice = undefined;
    var rad: [8]f64 = undefined;
    var k: usize = 0;
    while (k < n) : (k += 1) {
        const arc = arcs[found[k]];
        const start = sketchPointXY(points, arc.start_point_id) orelse return null;
        const end = sketchPointXY(points, arc.end_point_id) orelse return null;
        const center = sketchPointXY(points, arc.center_point_id) orelse return null;
        ends[k][0] = locate(verts[0..nv], start) orelse return null;
        ends[k][1] = locate(verts[0..nv], end) orelse return null;
        if (ends[k][0] == ends[k][1]) return null;
        slices[k] = minorSlice(center, arc.radius, start, end) orelse return null;
        rad[k] = arc.radius;
    }
    const slots = n * 2;
    var slot: usize = 0;
    while (slot < slots) : (slot += 1) {
        var other: usize = slot + 1;
        while (other < slots) : (other += 1) {
            if (ends[slot / 2][slot % 2] == ends[other / 2][other % 2]) return null;
        }
    }
    var link: [16]usize = undefined;
    slot = 0;
    while (slot < slots) : (slot += 1) {
        var hits: usize = 0;
        var hit: usize = 0;
        var other: usize = 0;
        while (other < slots) : (other += 1) {
            if (other == slot) continue;
            var block: [32]bool = @splat(false);
            var b: usize = 0;
            while (b < slots) : (b += 1) {
                if (b == slot or b == other) continue;
                block[ends[b / 2][b % 2]] = true;
            }
            var path: [32]usize = undefined;
            if (lineWalk(&adj, &deg, ends[slot / 2][slot % 2], ends[other / 2][other % 2], &block, &path) != null) {
                hits += 1;
                hit = other;
            }
        }
        if (hits != 1) return null;
        link[slot] = hit;
    }
    var poly: [64][2]f64 = undefined;
    var pn: usize = 0;
    poly[pn] = verts[ends[0][0]];
    pn += 1;
    var perim: f64 = 0;
    k = 0;
    while (k < n) : (k += 1) perim += slices[k].sweep * rad[k];
    var used: [8]bool = @splat(false);
    slot = 0;
    var step: usize = 0;
    while (step < n) : (step += 1) {
        const arc_i = slot / 2;
        if (used[arc_i]) return null;
        used[arc_i] = true;
        const twin_side: usize = if (slot % 2 == 0) 1 else 0;
        const twin_slot = arc_i * 2 + twin_side;
        const from_v = ends[arc_i][twin_side];
        if (pn == poly.len) return null;
        poly[pn] = verts[from_v];
        pn += 1;
        const next_slot = link[twin_slot];
        const to_v = ends[next_slot / 2][next_slot % 2];
        var block: [32]bool = @splat(false);
        var b: usize = 0;
        while (b < slots) : (b += 1) {
            if (b == twin_slot or b == next_slot) continue;
            block[ends[b / 2][b % 2]] = true;
        }
        var path: [32]usize = undefined;
        const npath = lineWalk(&adj, &deg, from_v, to_v, &block, &path) orelse return null;
        var p: usize = 1;
        while (p < npath) : (p += 1) {
            perim += pointDist(verts[path[p - 1]], verts[path[p]]);
            if (step + 1 == n and p + 1 == npath) break;
            if (pn == poly.len) return null;
            poly[pn] = verts[path[p]];
            pn += 1;
        }
        slot = next_slot;
    }
    if (slot != 0 or pn < 3) return null;
    var sum: f64 = 0;
    step = 0;
    while (step < pn) : (step += 1) {
        const p = poly[step];
        const q = poly[(step + 1) % pn];
        sum += p[0] * q[1] - q[0] * p[1];
    }
    const base = @abs(sum) * 0.5;
    var bump_sum: f64 = 0;
    step = 0;
    while (step < n) : (step += 1) {
        const bump = segmentBump(verts[ends[step][0]], verts[ends[step][1]], slices[step], poly[0..pn]) orelse return null;
        bump_sum += bump;
    }
    const area = base + bump_sum;
    if (!(area > 1e-8)) return null;
    return .{
        .area = area,
        .perimeter = perim,
        .pts = .{ verts[ends[0][0]], verts[ends[0][1]], slices[0].mid },
    };
}

fn lineWalk(
    adj: *const [32][8]usize,
    deg: *const [32]u8,
    from: usize,
    to: usize,
    block: *const [32]bool,
    out: *[32]usize,
) ?usize {
    var seen: [32]bool = @splat(false);
    var parent: [32]i32 = @splat(-1);
    var queue: [32]usize = undefined;
    seen[from] = true;
    queue[0] = from;
    var qh: usize = 0;
    var qt: usize = 1;
    while (qh < qt) {
        const cur = queue[qh];
        qh += 1;
        if (cur == to) break;
        var e: usize = 0;
        while (e < deg[cur]) : (e += 1) {
            const nxt = adj[cur][e];
            if (seen[nxt] or (block[nxt] and nxt != to)) continue;
            seen[nxt] = true;
            parent[nxt] = @intCast(cur);
            if (qt == queue.len) return null;
            queue[qt] = nxt;
            qt += 1;
        }
    }
    if (!seen[to]) return null;
    var rev: [32]usize = undefined;
    var rn: usize = 0;
    var cur: i32 = @intCast(to);
    while (cur >= 0) {
        if (rn == rev.len) return null;
        rev[rn] = @intCast(cur);
        rn += 1;
        if (cur == @as(i32, @intCast(from))) break;
        cur = parent[@intCast(cur)];
    }
    var pi: usize = 0;
    while (pi < rn) : (pi += 1) out[pi] = rev[rn - 1 - pi];
    return rn;
}

fn arcLoopPair(arcs: []const CadSketchArc2D, lines: []const CadSketchLine2D, points: []const CadSketchPoint2D) ?ArcLoopFace {
    var found: [2]usize = undefined;
    var n: usize = 0;
    for (arcs, 0..) |arc, i| {
        if (arc.is_construction != 0) continue;
        if (samePlace(points, arc.start_point_id, arc.end_point_id)) continue;
        if (!(arc.radius > 0) or !std.math.isFinite(arc.radius)) continue;
        if (chordJoins(lines, points, arc.start_point_id, arc.end_point_id)) continue;
        const radii = chordJoins(lines, points, arc.center_point_id, arc.start_point_id) and chordJoins(lines, points, arc.center_point_id, arc.end_point_id);
        if (radii) continue;
        if (n == 2) return null;
        found[n] = i;
        n += 1;
    }
    if (n != 2) return null;
    const first = arcs[found[0]];
    const second = arcs[found[1]];
    const a0 = sketchPointXY(points, first.start_point_id) orelse return null;
    const a1 = sketchPointXY(points, first.end_point_id) orelse return null;
    const b0 = sketchPointXY(points, second.start_point_id) orelse return null;
    const b1 = sketchPointXY(points, second.end_point_id) orelse return null;
    const c0 = sketchPointXY(points, first.center_point_id) orelse return null;
    const c1 = sketchPointXY(points, second.center_point_id) orelse return null;
    const slice0 = minorSlice(c0, first.radius, a0, a1) orelse return null;
    const slice1 = minorSlice(c1, second.radius, b0, b1) orelse return null;
    var verts: [32][2]f64 = undefined;
    var nv: usize = 0;
    var adj: [32][8]usize = undefined;
    var deg: [32]u8 = @splat(0);
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const pa = sketchPointXY(points, line.start_point_id) orelse continue;
        const pb = sketchPointXY(points, line.end_point_id) orelse continue;
        const ia = blk: {
            for (verts[0..nv], 0..) |v, k| if (pointDist(v, pa) <= 1e-9) break :blk k;
            if (nv == verts.len) return null;
            verts[nv] = pa;
            nv += 1;
            break :blk nv - 1;
        };
        const ib = blk: {
            for (verts[0..nv], 0..) |v, k| if (pointDist(v, pb) <= 1e-9) break :blk k;
            if (nv == verts.len) return null;
            verts[nv] = pb;
            nv += 1;
            break :blk nv - 1;
        };
        if (ia == ib or deg[ia] == 8 or deg[ib] == 8) continue;
        adj[ia][deg[ia]] = ib;
        deg[ia] += 1;
        adj[ib][deg[ib]] = ia;
        deg[ib] += 1;
    }
    const indexOf = struct {
        fn at(verts_in: []const [2]f64, p: [2]f64) ?usize {
            for (verts_in, 0..) |v, k| if (pointDist(v, p) <= 1e-9) return k;
            return null;
        }
    }.at;
    const ia0 = indexOf(verts[0..nv], a0) orelse return null;
    const ia1 = indexOf(verts[0..nv], a1) orelse return null;
    const ib0 = indexOf(verts[0..nv], b0) orelse return null;
    const ib1 = indexOf(verts[0..nv], b1) orelse return null;
    const pairings = [2][2]usize{ .{ ib0, ib1 }, .{ ib1, ib0 } };
    for (pairings) |pair| {
        var block: [32]bool = @splat(false);
        block[ia1] = true;
        block[pair[1]] = true;
        var path1: [32]usize = undefined;
        const n1 = lineWalk(&adj, &deg, ia0, pair[0], &block, &path1) orelse continue;
        var used: [32]bool = @splat(false);
        var step: usize = 0;
        while (step < n1) : (step += 1) used[path1[step]] = true;
        used[ia1] = false;
        used[pair[1]] = false;
        var path2: [32]usize = undefined;
        const n2 = lineWalk(&adj, &deg, ia1, pair[1], &used, &path2) orelse continue;
        var share = false;
        step = 0;
        while (step < n1) : (step += 1) {
            var t: usize = 0;
            while (t < n2) : (t += 1) {
                if (path1[step] == path2[t]) share = true;
            }
        }
        if (share) continue;
        var poly: [64][2]f64 = undefined;
        var pn: usize = 0;
        step = 0;
        while (step < n1) : (step += 1) {
            poly[pn] = verts[path1[step]];
            pn += 1;
        }
        var back: usize = n2;
        while (back > 0) {
            back -= 1;
            poly[pn] = verts[path2[back]];
            pn += 1;
        }
        var sum: f64 = 0;
        var perim = first.radius * slice0.sweep + second.radius * slice1.sweep;
        step = 0;
        while (step < pn) : (step += 1) {
            const p = poly[step];
            const q = poly[(step + 1) % pn];
            sum += p[0] * q[1] - q[0] * p[1];
            if (step + 1 < pn) perim += pointDist(p, q);
        }
        const base = @abs(sum) * 0.5;
        const bump0 = segmentBump(a0, a1, slice0, poly[0..pn]);
        const bump1 = segmentBump(verts[pair[0]], verts[pair[1]], slice1, poly[0..pn]);
        if (bump0 == null or bump1 == null) continue;
        const area = base + bump0.? + bump1.?;
        if (!(area > 1e-8)) continue;
        return .{
            .area = area,
            .perimeter = perim,
            .pts = .{ a0, a1, slice0.mid },
        };
    }
    return null;
}

fn segmentBump(start: [2]f64, end: [2]f64, slice: MinorSlice, poly: []const [2]f64) ?f64 {
    const arc_side = lineSide(start, end, slice.mid);
    if (!(@abs(arc_side) > 1e-8)) return null;
    for (poly) |p| {
        if (pointDist(p, start) <= 1e-9 or pointDist(p, end) <= 1e-9) continue;
        const side = lineSide(start, end, p);
        if (!(@abs(side) > 1e-8)) continue;
        return if (arc_side * side < 0) slice.area else -slice.area;
    }
    return null;
}

const ArcLoopFace = struct {
    area: f64,
    perimeter: f64,
    pts: [3][2]f64,
};

fn arcLoopFace(arcs: []const CadSketchArc2D, lines: []const CadSketchLine2D, points: []const CadSketchPoint2D) ?ArcLoopFace {
    var lone: ?usize = null;
    var extras: usize = 0;
    for (arcs, 0..) |arc, i| {
        if (arc.is_construction != 0) continue;
        if (samePlace(points, arc.start_point_id, arc.end_point_id)) continue;
        if (!(arc.radius > 0) or !std.math.isFinite(arc.radius)) continue;
        if (chordJoins(lines, points, arc.start_point_id, arc.end_point_id)) continue;
        const radii = chordJoins(lines, points, arc.center_point_id, arc.start_point_id) and chordJoins(lines, points, arc.center_point_id, arc.end_point_id);
        if (radii) continue;
        if (!arcTiedToLines(arc, lines, points)) continue;
        extras += 1;
        lone = i;
    }
    if (extras != 1) return null;
    const arc = arcs[lone.?];
    const start = sketchPointXY(points, arc.start_point_id) orelse return null;
    const end = sketchPointXY(points, arc.end_point_id) orelse return null;
    const center = sketchPointXY(points, arc.center_point_id) orelse return null;
    const slice = minorSlice(center, arc.radius, start, end) orelse return null;
    var verts: [32][2]f64 = undefined;
    var nv: usize = 0;
    var adj: [32][8]usize = undefined;
    var deg: [32]u8 = @splat(0);
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const a = sketchPointXY(points, line.start_point_id) orelse continue;
        const b = sketchPointXY(points, line.end_point_id) orelse continue;
        const ia = blk: {
            for (verts[0..nv], 0..) |v, k| if (pointDist(v, a) <= 1e-9) break :blk k;
            if (nv == verts.len) return null;
            verts[nv] = a;
            nv += 1;
            break :blk nv - 1;
        };
        const ib = blk: {
            for (verts[0..nv], 0..) |v, k| if (pointDist(v, b) <= 1e-9) break :blk k;
            if (nv == verts.len) return null;
            verts[nv] = b;
            nv += 1;
            break :blk nv - 1;
        };
        if (ia == ib) continue;
        if (deg[ia] == 8 or deg[ib] == 8) return null;
        adj[ia][deg[ia]] = ib;
        deg[ia] += 1;
        adj[ib][deg[ib]] = ia;
        deg[ib] += 1;
    }
    const start_i: usize = blk: {
        for (verts[0..nv], 0..) |v, k| if (pointDist(v, start) <= 1e-9) break :blk k;
        return null;
    };
    const end_i: usize = blk: {
        for (verts[0..nv], 0..) |v, k| if (pointDist(v, end) <= 1e-9) break :blk k;
        return null;
    };
    var seen: [32]bool = @splat(false);
    var parent: [32]i32 = @splat(-1);
    var queue: [32]usize = undefined;
    seen[start_i] = true;
    queue[0] = start_i;
    var qh: usize = 0;
    var qt: usize = 1;
    while (qh < qt) {
        const cur = queue[qh];
        qh += 1;
        if (cur == end_i) break;
        var e: usize = 0;
        while (e < deg[cur]) : (e += 1) {
            const nxt = adj[cur][e];
            if (seen[nxt]) continue;
            seen[nxt] = true;
            parent[nxt] = @intCast(cur);
            if (qt == queue.len) return null;
            queue[qt] = nxt;
            qt += 1;
        }
    }
    if (!seen[end_i]) return null;
    var rev: [32]usize = undefined;
    var rn: usize = 0;
    var cur: i32 = @intCast(end_i);
    while (cur >= 0) {
        if (rn == rev.len) return null;
        rev[rn] = @intCast(cur);
        rn += 1;
        if (cur == @as(i32, @intCast(start_i))) break;
        cur = parent[@intCast(cur)];
    }
    if (rn < 3) return null;
    var path: [32][2]f64 = undefined;
    var pi: usize = 0;
    while (pi < rn) : (pi += 1) path[pi] = verts[rev[rn - 1 - pi]];
    var sum: f64 = 0;
    var perim: f64 = arc.radius * slice.sweep;
    pi = 0;
    while (pi < rn) : (pi += 1) {
        const p = path[pi];
        const q = path[(pi + 1) % rn];
        sum += p[0] * q[1] - q[0] * p[1];
        if (pi + 1 < rn) perim += pointDist(p, q);
    }
    const poly = @abs(sum) * 0.5;
    var poly_side: f64 = 0;
    var sided = false;
    pi = 1;
    while (pi + 1 < rn) : (pi += 1) {
        const side = lineSide(start, end, path[pi]);
        if (@abs(side) > 1e-8) {
            poly_side = side;
            sided = true;
            break;
        }
    }
    if (!sided) return null;
    const arc_side = lineSide(start, end, slice.mid);
    if (!(@abs(arc_side) > 1e-8)) return null;
    const area = if (arc_side * poly_side < 0) poly + slice.area else poly - slice.area;
    if (!(area > 1e-8)) return null;
    return .{
        .area = area,
        .perimeter = perim,
        .pts = .{ start, end, slice.mid },
    };
}

fn chordJoins(lines: []const CadSketchLine2D, points: []const CadSketchPoint2D, start_id: u32, end_id: u32) bool {
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const forward = samePlace(points, line.start_point_id, start_id) and samePlace(points, line.end_point_id, end_id);
        const back = samePlace(points, line.start_point_id, end_id) and samePlace(points, line.end_point_id, start_id);
        if (forward or back) return true;
        const a = sketchPointXY(points, line.start_point_id) orelse continue;
        const b = sketchPointXY(points, line.end_point_id) orelse continue;
        const start = sketchPointXY(points, start_id) orelse return false;
        const end = sketchPointXY(points, end_id) orelse return false;
        if (distPointSeg(start, a, b) <= 1e-9 and distPointSeg(end, a, b) <= 1e-9) return true;
    }
    return chordSpanCovered(lines, points, start_id, end_id);
}

fn lessSpan(_: void, a: [2]f64, b: [2]f64) bool {
    return a[0] < b[0];
}

fn lineGap(a: [2]f64, b: [2]f64, p: [2]f64) f64 {
    const abx = b[0] - a[0];
    const aby = b[1] - a[1];
    const ab = @sqrt(abx * abx + aby * aby);
    if (!(ab > 1e-12)) return pointDist(p, a);
    return @abs(abx * (a[1] - p[1]) - aby * (a[0] - p[0])) / ab;
}

fn chordSpanCovered(lines: []const CadSketchLine2D, points: []const CadSketchPoint2D, start_id: u32, end_id: u32) bool {
    const start = sketchPointXY(points, start_id) orelse return false;
    const end = sketchPointXY(points, end_id) orelse return false;
    const dx = end[0] - start[0];
    const dy = end[1] - start[1];
    const len2 = dx * dx + dy * dy;
    if (!(len2 > 1e-18)) return false;
    var spans: [16][2]f64 = undefined;
    var n: usize = 0;
    for (lines) |line| {
        if (line.is_construction != 0) continue;
        const a = sketchPointXY(points, line.start_point_id) orelse continue;
        const b = sketchPointXY(points, line.end_point_id) orelse continue;
        if (lineGap(start, end, a) > 1e-8 or lineGap(start, end, b) > 1e-8) continue;
        var ta = ((a[0] - start[0]) * dx + (a[1] - start[1]) * dy) / len2;
        var tb = ((b[0] - start[0]) * dx + (b[1] - start[1]) * dy) / len2;
        if (ta > tb) {
            const tmp = ta;
            ta = tb;
            tb = tmp;
        }
        if (tb < -1e-9 or ta > 1.0 + 1e-9) continue;
        if (ta < 0) ta = 0;
        if (tb > 1) tb = 1;
        if (!(tb - ta > 1e-9)) continue;
        if (n == spans.len) return false;
        spans[n] = .{ ta, tb };
        n += 1;
    }
    if (n == 0) return false;
    std.mem.sort([2]f64, spans[0..n], {}, lessSpan);
    var covered: f64 = 0;
    for (spans[0..n]) |span| {
        if (span[0] > covered + 1e-8) return false;
        if (span[1] > covered) covered = span[1];
    }
    return covered >= 1.0 - 1e-8;
}

fn samePlace(points: []const CadSketchPoint2D, a: u32, b: u32) bool {
    if (a == b) return true;
    const pa = sketchPointXY(points, a) orelse return false;
    const pb = sketchPointXY(points, b) orelse return false;
    return pointDist(pa, pb) <= 1e-9;
}

fn sketchPointXY(points: []const CadSketchPoint2D, id: u32) ?[2]f64 {
    for (points) |p| {
        if (p.id == id) return .{ p.x, p.y };
    }
    return null;
}

var region_points: ?[]const CadSketchPoint2D = null;

pub fn bindRegionPoints(points: ?[]const CadSketchPoint2D) void {
    region_points = points;
}

pub fn boundRegionPoints() ?[]const CadSketchPoint2D {
    return region_points;
}

var trim_points: ?[]CadSketchPoint2D = null;

pub fn bindTrimPoints(points: ?[]CadSketchPoint2D) void {
    trim_points = points;
}

fn trimPoint(id: u32) ?*CadSketchPoint2D {
    const pts = trim_points orelse return null;
    for (pts) |*p| {
        if (p.id == id) return p;
    }
    return null;
}

fn shortenArc(arc: CadSketchArc2D, click_x: f64, click_y: f64) bool {
    const center = trimPoint(arc.center_point_id) orelse return false;
    const sp = trimPoint(arc.start_point_id) orelse return false;
    const ep = trimPoint(arc.end_point_id) orelse return false;
    if (!(arc.radius > 1e-9)) return false;
    const vx = click_x - center.x;
    const vy = click_y - center.y;
    const dist = @sqrt(vx * vx + vy * vy);
    if (@abs(dist - arc.radius) > 1e-3) return false;
    const px = center.x + vx / dist * arc.radius;
    const py = center.y + vy / dist * arc.radius;
    const a0 = std.math.atan2(sp.y - center.y, sp.x - center.x);
    const a1 = std.math.atan2(ep.y - center.y, ep.x - center.x);
    const ac = std.math.atan2(py - center.y, px - center.x);
    var sweep = a1 - a0;
    while (sweep > std.math.pi) sweep -= std.math.tau;
    while (sweep <= -std.math.pi) sweep += std.math.tau;
    var delta = ac - a0;
    while (delta > std.math.pi) delta -= std.math.tau;
    while (delta <= -std.math.pi) delta += std.math.tau;
    const on_arc = if (sweep >= 0)
        delta >= -1e-6 and delta <= sweep + 1e-6
    else
        delta <= 1e-6 and delta >= sweep - 1e-6;
    if (!on_arc) return false;
    const d0 = (px - sp.x) * (px - sp.x) + (py - sp.y) * (py - sp.y);
    const d1 = (px - ep.x) * (px - ep.x) + (py - ep.y) * (py - ep.y);
    if (d1 <= d0) {
        ep.x = px;
        ep.y = py;
    } else {
        sp.x = px;
        sp.y = py;
    }
    return true;
}

/// Shorten a line or arc to the click when the bound point table places that
/// click on the curve. Without those coordinates the curve is removed.
pub fn trimCurve(lines: []CadSketchLine2D, arcs: []CadSketchArc2D, curve_id: u32, click_x: f64, click_y: f64) !struct { line_count: usize, arc_count: usize } {
    for (lines, 0..) |ln, i| {
        if (ln.id != curve_id) continue;
        if (trimPoint(ln.start_point_id)) |sp| {
            if (trimPoint(ln.end_point_id)) |ep| {
                const dx = ep.x - sp.x;
                const dy = ep.y - sp.y;
                const len2 = dx * dx + dy * dy;
                if (len2 > 1e-12) {
                    const t = std.math.clamp(((click_x - sp.x) * dx + (click_y - sp.y) * dy) / len2, 0, 1);
                    const px = sp.x + t * dx;
                    const py = sp.y + t * dy;
                    const ox = px - click_x;
                    const oy = py - click_y;
                    if (ox * ox + oy * oy < 1e-6) {
                        const d0 = (click_x - sp.x) * (click_x - sp.x) + (click_y - sp.y) * (click_y - sp.y);
                        const d1 = (click_x - ep.x) * (click_x - ep.x) + (click_y - ep.y) * (click_y - ep.y);
                        if (d1 <= d0) {
                            ep.x = px;
                            ep.y = py;
                        } else {
                            sp.x = px;
                            sp.y = py;
                        }
                        return .{ .line_count = lines.len, .arc_count = arcs.len };
                    }
                }
            }
        }
        var k = i;
        while (k + 1 < lines.len) : (k += 1) lines[k] = lines[k + 1];
        return .{ .line_count = lines.len - 1, .arc_count = arcs.len };
    }
    for (arcs, 0..) |arc, i| {
        if (arc.id != curve_id) continue;
        if (shortenArc(arc, click_x, click_y)) {
            return .{ .line_count = lines.len, .arc_count = arcs.len };
        }
        var k = i;
        while (k + 1 < arcs.len) : (k += 1) arcs[k] = arcs[k + 1];
        return .{ .line_count = lines.len, .arc_count = arcs.len - 1 };
    }
    return error.NotFound;
}

// ---------------------------------------------------------------------------
// Unit Tests
// ---------------------------------------------------------------------------

test "Sketch2D - Polygon Area and Perimeter" {
    const pts = [_][2]f64{
        .{ 0.0, 0.0 },
        .{ 10.0, 0.0 },
        .{ 10.0, 10.0 },
        .{ 0.0, 10.0 },
    };
    const area = computePolygonArea(&pts);
    const perim = computePolygonPerimeter(&pts);

    try std.testing.expectApproxEqAbs(@as(f64, 100.0), area, 1e-6);
    try std.testing.expectApproxEqAbs(@as(f64, 40.0), perim, 1e-6);
}

test "Sketch2D - Wire Offset" {
    const pts = [_][2]f64{
        .{ 0.0, 0.0 },
        .{ 10.0, 0.0 },
        .{ 10.0, 10.0 },
        .{ 0.0, 10.0 },
    };
    const off = try offsetWire(std.testing.allocator, &pts, 2.0);
    defer std.testing.allocator.free(off);

    try std.testing.expectEqual(pts.len, off.len);
}

test "Sketch2D - Linear Pattern" {
    const pts = [_][2]f64{
        .{ 0.0, 0.0 },
        .{ 2.0, 0.0 },
    };
    const grid = try pattern2D(
        std.testing.allocator,
        &pts,
        0, // linear
        2, 10.0,
        2, 10.0,
        0, 0, 0,
    );
    defer {
        for (grid) |s| std.testing.allocator.free(s);
        std.testing.allocator.free(grid);
    }

    try std.testing.expectEqual(@as(usize, 4), grid.len);
}
