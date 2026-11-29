const std = @import("std");

pub const SectionPlane = struct {
    point: [3]f64,
    normal: [3]f64,
};

pub const SectionHatchLine = struct {
    x0: f64,
    y0: f64,
    x1: f64,
    y1: f64,
};

pub const SectionSlicer = struct {
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator) SectionSlicer {
        return .{ .allocator = allocator };
    }

    /// Generates ANSI31 45-degree cross-hatching lines inside sliced planar region bounds
    pub fn generateCrossHatching(
        self: *SectionSlicer,
        min_x: f64,
        max_x: f64,
        min_y: f64,
        max_y: f64,
        spacing: f64,
    ) !std.ArrayListUnmanaged(SectionHatchLine) {
        var lines: std.ArrayListUnmanaged(SectionHatchLine) = .empty;
        errdefer lines.deinit(self.allocator);

        var c = min_x - (max_y - min_y);
        const limit = max_x + (max_y - min_y);

        while (c < limit) : (c += spacing) {
            try lines.append(self.allocator, .{
                .x0 = c,
                .y0 = min_y,
                .x1 = c + (max_y - min_y),
                .y1 = max_y,
            });
        }

        return lines;
    }

    /// Intersect a triangle mesh with a plane. `normal` points toward the removed half-space.
    /// The returned loops are in the plane's 2D basis and `area` is the sum of their absolute areas.
    pub fn sliceMesh(
        self: *SectionSlicer,
        vertices: []const [3]f64,
        indices: []const u32,
        plane_point: [3]f64,
        plane_normal: [3]f64,
    ) !SectionCut {
        const nlen = length3(plane_normal);
        if (nlen < 1e-12) return error.InvalidPlane;
        const n = scale3(plane_normal, 1.0 / nlen);
        const basis = planeBasis(n);

        var segments: std.ArrayListUnmanaged(SectionSegment) = .empty;
        defer segments.deinit(self.allocator);

        const tri_count = indices.len / 3;
        var t: usize = 0;
        while (t < tri_count) : (t += 1) {
            const ia = indices[t * 3 + 0];
            const ib = indices[t * 3 + 1];
            const ic = indices[t * 3 + 2];
            if (ia >= vertices.len or ib >= vertices.len or ic >= vertices.len) continue;
            const p = [3][3]f64{ vertices[ia], vertices[ib], vertices[ic] };
            const d = [3]f64{
                distToPlane(p[0], plane_point, n),
                distToPlane(p[1], plane_point, n),
                distToPlane(p[2], plane_point, n),
            };
            const face_on_plane = @abs(d[0]) <= plane_eps and @abs(d[1]) <= plane_eps and @abs(d[2]) <= plane_eps;
            var planar_edges: usize = 0;
            var e: usize = 0;
            while (e < 3) : (e += 1) {
                const a = e;
                const b = (e + 1) % 3;
                if (@abs(d[a]) <= plane_eps and @abs(d[b]) <= plane_eps) {
                    if (dist2(p[a], p[b]) > plane_eps * plane_eps) {
                        try pushSegment(&segments, self.allocator, p[a], p[b], face_on_plane);
                    }
                    planar_edges += 1;
                }
            }
            if (planar_edges > 0) continue;

            var hits: [3][3]f64 = undefined;
            var n_hits: usize = 0;
            e = 0;
            while (e < 3) : (e += 1) {
                const a = e;
                const b = (e + 1) % 3;
                if (edgeCrossing(p[a], p[b], d[a], d[b])) |hit| {
                    var duplicate = false;
                    for (hits[0..n_hits]) |prev| {
                        if (dist2(prev, hit) <= plane_eps * plane_eps) duplicate = true;
                    }
                    if (!duplicate and n_hits < 3) {
                        hits[n_hits] = hit;
                        n_hits += 1;
                    }
                }
            }
            if (n_hits == 2) try pushSegment(&segments, self.allocator, hits[0], hits[1], false);
        }

        var boundary: std.ArrayListUnmanaged(SectionSegment) = .empty;
        defer boundary.deinit(self.allocator);
        for (segments.items) |seg| {
            // An edge shared by two faces that both lie in the plane is interior to the cut.
            // An edge emitted by a face the plane only cuts through is part of the boundary.
            if (seg.coplanar_count < 2) try boundary.append(self.allocator, seg);
        }

        var cut = SectionCut{
            .loops = .empty,
            .area = 0,
        };
        errdefer cut.deinit(self.allocator);

        var used = try self.allocator.alloc(bool, boundary.items.len);
        defer self.allocator.free(used);
        @memset(used, false);

        var start_i: usize = 0;
        while (start_i < boundary.items.len) : (start_i += 1) {
            if (used[start_i]) continue;
            used[start_i] = true;
            var loop3: std.ArrayListUnmanaged([3]f64) = .empty;
            defer loop3.deinit(self.allocator);
            try loop3.append(self.allocator, boundary.items[start_i].a);
            try loop3.append(self.allocator, boundary.items[start_i].b);
            var cursor = boundary.items[start_i].b;
            var guard: usize = 0;
            while (guard < boundary.items.len) : (guard += 1) {
                if (loop3.items.len >= 3 and dist2(cursor, loop3.items[0]) <= chain_eps) break;
                var found = false;
                for (boundary.items, 0..) |seg, si| {
                    if (used[si]) continue;
                    if (dist2(seg.a, cursor) <= chain_eps) {
                        used[si] = true;
                        try loop3.append(self.allocator, seg.b);
                        cursor = seg.b;
                        found = true;
                        break;
                    } else if (dist2(seg.b, cursor) <= chain_eps) {
                        used[si] = true;
                        try loop3.append(self.allocator, seg.a);
                        cursor = seg.a;
                        found = true;
                        break;
                    }
                }
                if (!found) break;
            }
            if (loop3.items.len >= 4 and dist2(loop3.items[loop3.items.len - 1], loop3.items[0]) <= chain_eps) {
                _ = loop3.pop();
            }
            if (loop3.items.len < 3) continue;

            var loop2: std.ArrayListUnmanaged([2]f64) = .empty;
            errdefer loop2.deinit(self.allocator);
            for (loop3.items) |p3| {
                try loop2.append(self.allocator, .{ dot3(p3, basis.u), dot3(p3, basis.v) });
            }
            cut.area += @abs(shoelace(loop2.items));
            try cut.loops.append(self.allocator, loop2);
        }

        return cut;
    }
};

pub const SectionCut = struct {
    loops: std.ArrayListUnmanaged(std.ArrayListUnmanaged([2]f64)) = .empty,
    area: f64 = 0,

    pub fn deinit(self: *SectionCut, alloc: std.mem.Allocator) void {
        for (self.loops.items) |*loop| loop.deinit(alloc);
        self.loops.deinit(alloc);
    }
};

const plane_eps: f64 = 1e-8;
const chain_eps: f64 = 1e-12;

const SectionSegment = struct {
    a: [3]f64,
    b: [3]f64,
    coplanar_count: u32 = 0,
};

fn pushSegment(segments: *std.ArrayListUnmanaged(SectionSegment), alloc: std.mem.Allocator, a: [3]f64, b: [3]f64, face_on_plane: bool) !void {
    for (segments.items) |*seg| {
        const same = (dist2(seg.a, a) <= chain_eps and dist2(seg.b, b) <= chain_eps) or
            (dist2(seg.a, b) <= chain_eps and dist2(seg.b, a) <= chain_eps);
        if (same) {
            if (face_on_plane) seg.coplanar_count += 1;
            return;
        }
    }
    try segments.append(alloc, .{
        .a = a,
        .b = b,
        .coplanar_count = if (face_on_plane) 1 else 0,
    });
}

fn edgeCrossing(p: [3]f64, q: [3]f64, dp: f64, dq: f64) ?[3]f64 {
    const p_on = @abs(dp) <= plane_eps;
    const q_on = @abs(dq) <= plane_eps;
    if (p_on and q_on) return null;
    if (p_on) return p;
    if (q_on) return q;
    if (dp * dq > 0.0) return null;
    const t = dp / (dp - dq);
    return .{
        p[0] + t * (q[0] - p[0]),
        p[1] + t * (q[1] - p[1]),
        p[2] + t * (q[2] - p[2]),
    };
}

fn distToPlane(p: [3]f64, origin: [3]f64, n: [3]f64) f64 {
    return (p[0] - origin[0]) * n[0] + (p[1] - origin[1]) * n[1] + (p[2] - origin[2]) * n[2];
}

fn length3(v: [3]f64) f64 {
    return @sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
}

fn scale3(v: [3]f64, s: f64) [3]f64 {
    return .{ v[0] * s, v[1] * s, v[2] * s };
}

fn dot3(a: [3]f64, b: [3]f64) f64 {
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
}

fn cross3(a: [3]f64, b: [3]f64) [3]f64 {
    return .{
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    };
}

fn dist2(a: [3]f64, b: [3]f64) f64 {
    const d = [3]f64{ a[0] - b[0], a[1] - b[1], a[2] - b[2] };
    return dot3(d, d);
}

fn planeBasis(n: [3]f64) struct { u: [3]f64, v: [3]f64 } {
    const helper: [3]f64 = if (@abs(n[2]) < 0.9) .{ 0, 0, 1 } else .{ 1, 0, 0 };
    const u = scale3(cross3(n, helper), 1.0 / length3(cross3(n, helper)));
    return .{ .u = u, .v = cross3(n, u) };
}

fn shoelace(loop: []const [2]f64) f64 {
    var sum: f64 = 0;
    for (loop, 0..) |p, i| {
        const q = loop[(i + 1) % loop.len];
        sum += p[0] * q[1] - q[0] * p[1];
    }
    return 0.5 * sum;
}

test "SectionSlicer cross hatching" {
    var slicer = SectionSlicer.init(std.testing.allocator);
    var hatches = try slicer.generateCrossHatching(0.0, 10.0, 0.0, 10.0, 2.5);
    defer hatches.deinit(std.testing.allocator);

    try std.testing.expect(hatches.items.len > 0);
}

fn cubeMesh(a: f64) struct { verts: [8][3]f64, tris: [36]u32 } {
    return .{
        .verts = .{
            .{ 0, 0, 0 }, .{ a, 0, 0 }, .{ a, a, 0 }, .{ 0, a, 0 },
            .{ 0, 0, a }, .{ a, 0, a }, .{ a, a, a }, .{ 0, a, a },
        },
        .tris = .{
            0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7, 0, 1, 5, 0, 5, 4,
            3, 6, 2, 3, 7, 6, 0, 4, 7, 0, 7, 3, 1, 2, 6, 1, 6, 5,
        },
    };
}

test "section plane cuts a cube and a missed plane does not" {
    var slicer = SectionSlicer.init(std.testing.allocator);
    const cube = cubeMesh(10.0);

    var mid = try slicer.sliceMesh(&cube.verts, &cube.tris, .{ 5, 5, 5 }, .{ 0, 0, 1 });
    defer mid.deinit(std.testing.allocator);
    try std.testing.expectApproxEqAbs(@as(f64, 100.0), mid.area, 1e-6);
    try std.testing.expect(mid.loops.items.len == 1);

    var miss = try slicer.sliceMesh(&cube.verts, &cube.tris, .{ 0, 0, 100 }, .{ 0, 0, 1 });
    defer miss.deinit(std.testing.allocator);
    try std.testing.expectApproxEqAbs(@as(f64, 0.0), miss.area, 1e-9);
    try std.testing.expect(miss.loops.items.len == 0);

    var diagonal = try slicer.sliceMesh(&cube.verts, &cube.tris, .{ 5, 5, 5 }, .{ 1, 1, 0 });
    defer diagonal.deinit(std.testing.allocator);
    try std.testing.expectApproxEqAbs(@as(f64, 100.0 * @sqrt(2.0)), diagonal.area, 1e-4);
}
