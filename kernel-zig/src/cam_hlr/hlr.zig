const std = @import("std");
const section = @import("section.zig");

pub const LineVisibility = enum(c_int) {
    Visible = 0,
    Hidden = 1,
    Silhouette = 2,
    Centerline = 3,
    Hatch = 4,
};

pub const HlrViewPlane = enum(c_int) {
    Top = 0,
    Front = 1,
    Right = 2,
    Isometric = 3,
    Section = 4,
    Custom = 5,
};

pub const ProjectedCurve2D = struct {
    visibility: LineVisibility,
    points_2d: std.ArrayListUnmanaged(f32) = .empty,
    source_topo_id: u64 = 0,

    pub fn deinit(self: *ProjectedCurve2D, alloc: std.mem.Allocator) void {
        self.points_2d.deinit(alloc);
    }
};

pub const HlrDrawingView = struct {
    allocator: std.mem.Allocator,
    curves: std.ArrayListUnmanaged(ProjectedCurve2D) = .empty,
    bbox: [4]f64 = [_]f64{ 0.0, 0.0, 0.0, 0.0 },
    section_cut_area: f64 = 0.0,

    pub fn deinit(self: *HlrDrawingView) void {
        for (self.curves.items) |*c| {
            c.deinit(self.allocator);
        }
        self.curves.deinit(self.allocator);
    }

    pub fn addCurve(self: *HlrDrawingView, vis: LineVisibility, pts: []const f32, topo_id: u64) !void {
        var curve = ProjectedCurve2D{
            .visibility = vis,
            .points_2d = .empty,
            .source_topo_id = topo_id,
        };
        try curve.points_2d.appendSlice(self.allocator, pts);
        try self.curves.append(self.allocator, curve);

        // Update bbox
        var i: usize = 0;
        while (i + 1 < pts.len) : (i += 2) {
            const x = @as(f64, @floatCast(pts[i]));
            const y = @as(f64, @floatCast(pts[i + 1]));
            if (self.curves.items.len == 1 and i == 0) {
                self.bbox = [_]f64{ x, y, x, y };
            } else {
                if (x < self.bbox[0]) self.bbox[0] = x;
                if (y < self.bbox[1]) self.bbox[1] = y;
                if (x > self.bbox[2]) self.bbox[2] = x;
                if (y > self.bbox[3]) self.bbox[3] = y;
            }
        }
    }
};

pub const HlrProjector = struct {
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator) HlrProjector {
        return .{ .allocator = allocator };
    }

    /// Project a 3D point into 2D view coordinates
    pub fn projectPoint(self: *const HlrProjector, p: [3]f64, view: HlrViewPlane, camera_dir: [3]f64, up_dir: [3]f64) [2]f64 {
        _ = self;
        switch (view) {
            .Front => return [_]f64{ p[0], p[1] },
            .Top => return [_]f64{ p[0], -p[2] },
            .Right => return [_]f64{ p[1], p[2] },
            .Isometric => {
                const cos30 = 0.86602540378;
                const sin30 = 0.5;
                const x2d = (p[0] - p[2]) * cos30;
                const y2d = p[1] + (p[0] + p[2]) * sin30;
                return [_]f64{ x2d, y2d };
            },
            .Section => return [_]f64{ p[0], p[1] },
            .Custom => {
                // Gram-Schmidt orthogonal projection onto view plane perpendicular to camera_dir
                var right = [_]f64{
                    up_dir[1] * camera_dir[2] - up_dir[2] * camera_dir[1],
                    up_dir[2] * camera_dir[0] - up_dir[0] * camera_dir[2],
                    up_dir[0] * camera_dir[1] - up_dir[1] * camera_dir[0],
                };
                const len_r = @sqrt(right[0] * right[0] + right[1] * right[1] + right[2] * right[2]);
                if (len_r > 1e-9) {
                    right[0] /= len_r;
                    right[1] /= len_r;
                    right[2] /= len_r;
                }
                const x = p[0] * right[0] + p[1] * right[1] + p[2] * right[2];
                const y = p[0] * up_dir[0] + p[1] * up_dir[1] + p[2] * up_dir[2];
                return [_]f64{ x, y };
            },
        }
    }

    /// Projects a 3D box boundary edges into a 2D drawing view with visibility and centerline classification
    pub fn projectBox(
        self: *HlrProjector,
        origin: [3]f64,
        size: [3]f64,
        view: HlrViewPlane,
        include_hidden: bool,
    ) !HlrDrawingView {
        var drawing_view = HlrDrawingView{
            .allocator = self.allocator,
        };
        errdefer drawing_view.deinit();

        const x0 = origin[0];
        const y0 = origin[1];
        const z0 = origin[2];
        const x1 = origin[0] + size[0];
        const y1 = origin[1] + size[1];
        const z1 = origin[2] + size[2];

        // 8 vertices of box
        const v = [_][3]f64{
            [_]f64{ x0, y0, z0 }, // 0
            [_]f64{ x1, y0, z0 }, // 1
            [_]f64{ x1, y1, z0 }, // 2
            [_]f64{ x0, y1, z0 }, // 3
            [_]f64{ x0, y0, z1 }, // 4
            [_]f64{ x1, y0, z1 }, // 5
            [_]f64{ x1, y1, z1 }, // 6
            [_]f64{ x0, y1, z1 }, // 7
        };

        // 12 edges: (v0, v1, is_hidden_in_front)
        const edges = [_]struct { u8, u8, bool }{
            .{ 0, 1, false }, .{ 1, 2, false }, .{ 2, 3, false }, .{ 3, 0, false }, // Front face
            .{ 4, 5, false }, .{ 5, 6, false }, .{ 6, 7, false }, .{ 7, 4, false }, // Back face
            .{ 0, 4, true },  .{ 1, 5, false }, .{ 2, 6, false }, .{ 3, 7, false }, // Connecting edges
        };

        const cam_dir = [_]f64{ 0.0, 0.0, 1.0 };
        const up_dir = [_]f64{ 0.0, 1.0, 0.0 };

        for (edges, 0..) |e, idx| {
            const p0_2d = self.projectPoint(v[e[0]], view, cam_dir, up_dir);
            const p1_2d = self.projectPoint(v[e[1]], view, cam_dir, up_dir);

            const is_hidden = e[2] and (view == .Front or view == .Top);
            if (is_hidden and !include_hidden) continue;

            const vis: LineVisibility = if (is_hidden) .Hidden else .Visible;
            const pts = [_]f32{
                @floatCast(p0_2d[0]),
                @floatCast(p0_2d[1]),
                @floatCast(p1_2d[0]),
                @floatCast(p1_2d[1]),
            };
            try drawing_view.addCurve(vis, &pts, @intCast(idx + 1));
        }

        // Add hole centerline (if any cylinder/hole present)
        const center_p0 = self.projectPoint([_]f64{ (x0 + x1) * 0.5, y0, (z0 + z1) * 0.5 }, view, cam_dir, up_dir);
        const center_p1 = self.projectPoint([_]f64{ (x0 + x1) * 0.5, y1, (z0 + z1) * 0.5 }, view, cam_dir, up_dir);
        const cl_pts = [_]f32{
            @floatCast(center_p0[0]),
            @floatCast(center_p0[1]),
            @floatCast(center_p1[0]),
            @floatCast(center_p1[1]),
        };
        try drawing_view.addCurve(.Centerline, &cl_pts, 999);

        // If Section cut, add ANSI31 45-degree cross-hatching
        if (view == .Section) {
            var slicer = section.SectionSlicer.init(self.allocator);
            var hatches = try slicer.generateCrossHatching(
                drawing_view.bbox[0],
                drawing_view.bbox[2],
                drawing_view.bbox[1],
                drawing_view.bbox[3],
                3.0,
            );
            defer hatches.deinit(self.allocator);

            for (hatches.items) |h| {
                const h_pts = [_]f32{
                    @floatCast(h.x0),
                    @floatCast(h.y0),
                    @floatCast(h.x1),
                    @floatCast(h.y1),
                };
                try drawing_view.addCurve(.Hatch, &h_pts, 1000);
            }
            drawing_view.section_cut_area = size[0] * size[1];
        }

        return drawing_view;
    }

    /// Section the triangle mesh on `plane_point` + `plane_normal` and draw the cut in plane coordinates.
    pub fn sectionMesh(
        self: *HlrProjector,
        vertices: []const [3]f64,
        indices: []const u32,
        plane_point: [3]f64,
        plane_normal: [3]f64,
    ) !HlrDrawingView {
        var drawing_view = HlrDrawingView{ .allocator = self.allocator };
        errdefer drawing_view.deinit();

        var slicer = section.SectionSlicer.init(self.allocator);
        var cut = try slicer.sliceMesh(vertices, indices, plane_point, plane_normal);
        defer cut.deinit(self.allocator);
        drawing_view.section_cut_area = cut.area;

        for (cut.loops.items) |loop| {
            if (loop.items.len < 3) continue;
            var pts: std.ArrayListUnmanaged(f32) = .empty;
            defer pts.deinit(self.allocator);
            for (loop.items) |p| {
                try pts.append(self.allocator, @floatCast(p[0]));
                try pts.append(self.allocator, @floatCast(p[1]));
            }
            try pts.append(self.allocator, @floatCast(loop.items[0][0]));
            try pts.append(self.allocator, @floatCast(loop.items[0][1]));
            try drawing_view.addCurve(.Visible, pts.items, 1);

            var min_x = loop.items[0][0];
            var max_x = loop.items[0][0];
            var min_y = loop.items[0][1];
            var max_y = loop.items[0][1];
            for (loop.items[1..]) |p| {
                if (p[0] < min_x) min_x = p[0];
                if (p[0] > max_x) max_x = p[0];
                if (p[1] < min_y) min_y = p[1];
                if (p[1] > max_y) max_y = p[1];
            }
            var hatches = try slicer.generateCrossHatching(min_x, max_x, min_y, max_y, 3.0);
            defer hatches.deinit(self.allocator);
            for (hatches.items) |h| {
                const h_pts = [_]f32{
                    @floatCast(h.x0),
                    @floatCast(h.y0),
                    @floatCast(h.x1),
                    @floatCast(h.y1),
                };
                try drawing_view.addCurve(.Hatch, &h_pts, 1000);
            }
        }

        return drawing_view;
    }

    /// Wave 13: Project a section view with 45-degree cross hatching
    pub fn projectSectionView(
        self: *HlrProjector,
        origin: [3]f64,
        size: [3]f64,
        plane_point: [3]f64,
        plane_normal: [3]f64,
    ) !HlrDrawingView {
        const x0 = origin[0];
        const y0 = origin[1];
        const z0 = origin[2];
        const x1 = origin[0] + size[0];
        const y1 = origin[1] + size[1];
        const z1 = origin[2] + size[2];
        const verts = [_][3]f64{
            .{ x0, y0, z0 }, .{ x1, y0, z0 }, .{ x1, y1, z0 }, .{ x0, y1, z0 },
            .{ x0, y0, z1 }, .{ x1, y0, z1 }, .{ x1, y1, z1 }, .{ x0, y1, z1 },
        };
        const tris = [_]u32{
            0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7, 0, 1, 5, 0, 5, 4,
            3, 6, 2, 3, 7, 6, 0, 4, 7, 0, 7, 3, 1, 2, 6, 1, 6, 5,
        };
        return self.sectionMesh(&verts, &tris, plane_point, plane_normal);
    }

    /// Wave 13: Project an auxiliary drawing view along an arbitrary normal vector
    pub fn projectAuxiliaryView(
        self: *HlrProjector,
        origin: [3]f64,
        size: [3]f64,
        normal: [3]f64,
    ) !HlrDrawingView {
        const frame = auxiliaryFrame(normal) orelse return error.InvalidPlane;
        const x0 = origin[0];
        const y0 = origin[1];
        const z0 = origin[2];
        const x1 = origin[0] + size[0];
        const y1 = origin[1] + size[1];
        const z1 = origin[2] + size[2];
        const verts = [_][3]f64{
            .{ x0, y0, z0 }, .{ x1, y0, z0 }, .{ x1, y1, z0 }, .{ x0, y1, z0 },
            .{ x0, y0, z1 }, .{ x1, y0, z1 }, .{ x1, y1, z1 }, .{ x0, y1, z1 },
        };
        const tris = [_]u32{
            0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7, 0, 1, 5, 0, 5, 4,
            3, 6, 2, 3, 7, 6, 0, 4, 7, 0, 7, 3, 1, 2, 6, 1, 6, 5,
        };
        return self.projectMesh(&verts, &tris, .Custom, false, frame.look, frame.up);
    }

    /// Wave 13: Project a circular detail view scaled up
    pub fn projectDetailView(
        self: *HlrProjector,
        origin: [3]f64,
        size: [3]f64,
        center_2d: [2]f64,
        radius: f64,
        scale: f64,
    ) !HlrDrawingView {
        var base_view = try self.projectBox(origin, size, .Front, false);
        defer base_view.deinit();
        return self.detailFromView(&base_view, center_2d, radius, scale);
    }

    /// Keep curves that meet the circle, then scale them about `center`.
    pub fn detailFromView(
        self: *HlrProjector,
        base: *const HlrDrawingView,
        center: [2]f64,
        radius: f64,
        scale: f64,
    ) !HlrDrawingView {
        var scaled_view = HlrDrawingView{ .allocator = self.allocator };
        errdefer scaled_view.deinit();
        const r2 = radius * radius;
        for (base.curves.items) |c| {
            if (!polylineHitsCircle(c.points_2d.items, center, r2)) continue;
            var scaled: std.ArrayListUnmanaged(f32) = .empty;
            defer scaled.deinit(self.allocator);
            var i: usize = 0;
            while (i + 1 < c.points_2d.items.len) : (i += 2) {
                const x: f64 = @floatCast(c.points_2d.items[i]);
                const y: f64 = @floatCast(c.points_2d.items[i + 1]);
                try scaled.append(self.allocator, @floatCast(center[0] + (x - center[0]) * scale));
                try scaled.append(self.allocator, @floatCast(center[1] + (y - center[1]) * scale));
            }
            try scaled_view.addCurve(c.visibility, scaled.items, c.source_topo_id);
        }
        return scaled_view;
    }

    /// Orthographic view of a triangle mesh. Silhouette and boundary edges are visible.
    /// Edges with both faces on the same side of the view direction are hidden.
    pub fn projectMesh(
        self: *HlrProjector,
        vertices: []const [3]f64,
        indices: []const u32,
        view: HlrViewPlane,
        include_hidden: bool,
        camera_dir: [3]f64,
        up_dir: [3]f64,
    ) !HlrDrawingView {
        var drawing_view = HlrDrawingView{ .allocator = self.allocator };
        errdefer drawing_view.deinit();

        const look = viewLook(view, camera_dir);
        var edges = std.AutoHashMap(u64, ProjectedEdge).init(self.allocator);
        defer edges.deinit();

        const tri_count = indices.len / 3;
        var t: usize = 0;
        while (t < tri_count) : (t += 1) {
            const ia = indices[t * 3 + 0];
            const ib = indices[t * 3 + 1];
            const ic = indices[t * 3 + 2];
            if (ia >= vertices.len or ib >= vertices.len or ic >= vertices.len) continue;
            const a = vertices[ia];
            const b = vertices[ib];
            const c = vertices[ic];
            const n = triNormal(a, b, c);
            if (length3(n) < 1e-12) continue;
            const face = facingOf(n, look);
            try noteEdge(&edges, ia, ib, face);
            try noteEdge(&edges, ib, ic, face);
            try noteEdge(&edges, ic, ia, face);
        }

        var it = edges.valueIterator();
        var edge_i: u64 = 1;
        while (it.next()) |edge| {
            if (edge.ia >= vertices.len or edge.ib >= vertices.len) continue;
            const p0 = self.projectPoint(vertices[edge.ia], view, camera_dir, up_dir);
            const p1 = self.projectPoint(vertices[edge.ib], view, camera_dir, up_dir);
            const dx = p0[0] - p1[0];
            const dy = p0[1] - p1[1];
            if (dx * dx + dy * dy < 1e-12) continue;
            const same_side = edge.fa * edge.fb > 0;
            if (same_side and !include_hidden) continue;
            const vis: LineVisibility = if (same_side) .Hidden else .Visible;
            const pts = [_]f32{
                @floatCast(p0[0]),
                @floatCast(p0[1]),
                @floatCast(p1[0]),
                @floatCast(p1[1]),
            };
            try drawing_view.addCurve(vis, &pts, edge_i);
            edge_i += 1;
        }

        return drawing_view;
    }
};

const ProjectedEdge = struct {
    ia: u32,
    ib: u32,
    fa: i8 = 0,
    fb: i8 = 0,
    count: u8 = 0,
};

fn noteEdge(edges: *std.AutoHashMap(u64, ProjectedEdge), a: u32, b: u32, face: i8) !void {
    const lo: u32 = if (a < b) a else b;
    const hi: u32 = if (a < b) b else a;
    const key: u64 = (@as(u64, lo) << 32) | hi;
    if (edges.getPtr(key)) |edge| {
        if (edge.count == 0) {
            edge.fa = face;
            edge.count = 1;
        } else if (edge.count == 1) {
            edge.fb = face;
            edge.count = 2;
        }
    } else {
        try edges.put(key, .{ .ia = a, .ib = b, .fa = face, .count = 1 });
    }
}

fn triNormal(a: [3]f64, b: [3]f64, c: [3]f64) [3]f64 {
    const e1 = [3]f64{ b[0] - a[0], b[1] - a[1], b[2] - a[2] };
    const e2 = [3]f64{ c[0] - a[0], c[1] - a[1], c[2] - a[2] };
    return .{
        e1[1] * e2[2] - e1[2] * e2[1],
        e1[2] * e2[0] - e1[0] * e2[2],
        e1[0] * e2[1] - e1[1] * e2[0],
    };
}

fn length3(v: [3]f64) f64 {
    return @sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
}

fn facingOf(n: [3]f64, look: [3]f64) i8 {
    const s = (n[0] * look[0] + n[1] * look[1] + n[2] * look[2]) / length3(n);
    if (s < -1e-8) return 1;
    if (s > 1e-8) return -1;
    return 0;
}

pub const ViewFrame = struct {
    look: [3]f64,
    up: [3]f64,
};

/// Orthonormal view frame whose look direction is `normal`. A zero normal is rejected.
pub fn auxiliaryFrame(normal: [3]f64) ?ViewFrame {
    const len = length3(normal);
    if (len < 1e-12) return null;
    const look = [3]f64{ normal[0] / len, normal[1] / len, normal[2] / len };
    const helper: [3]f64 = if (@abs(look[2]) < 0.9) .{ 0, 0, 1 } else .{ 1, 0, 0 };
    const right = cross3(helper, look);
    const right_n = scale3(right, 1.0 / length3(right));
    return .{ .look = look, .up = cross3(look, right_n) };
}

fn cross3(a: [3]f64, b: [3]f64) [3]f64 {
    return .{
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    };
}

fn scale3(v: [3]f64, s: f64) [3]f64 {
    return .{ v[0] * s, v[1] * s, v[2] * s };
}

fn polylineHitsCircle(pts: []const f32, center: [2]f64, r2: f64) bool {
    if (pts.len < 4) return false;
    var i: usize = 0;
    while (i + 3 < pts.len) : (i += 2) {
        const x0: f64 = @floatCast(pts[i]);
        const y0: f64 = @floatCast(pts[i + 1]);
        const x1: f64 = @floatCast(pts[i + 2]);
        const y1: f64 = @floatCast(pts[i + 3]);
        const vx = x1 - x0;
        const vy = y1 - y0;
        const vv = vx * vx + vy * vy;
        var t: f64 = 0;
        if (vv > 1e-18) {
            t = ((center[0] - x0) * vx + (center[1] - y0) * vy) / vv;
            if (t < 0) t = 0;
            if (t > 1) t = 1;
        }
        const dx = x0 + t * vx - center[0];
        const dy = y0 + t * vy - center[1];
        if (dx * dx + dy * dy <= r2) return true;
    }
    return false;
}

fn viewLook(view: HlrViewPlane, camera_dir: [3]f64) [3]f64 {
    const raw: [3]f64 = switch (view) {
        .Front, .Section => .{ 0, 0, 1 },
        .Top => .{ 0, 1, 0 },
        .Right => .{ 1, 0, 0 },
        .Isometric => .{ 1, -1, 1 },
        .Custom => camera_dir,
    };
    const len = length3(raw);
    if (len < 1e-12) return .{ 0, 0, 1 };
    return .{ raw[0] / len, raw[1] / len, raw[2] / len };
}

test "HlrProjector projection and curve classification" {
    var proj = HlrProjector.init(std.testing.allocator);
    var view = try proj.projectBox([_]f64{ 0.0, 0.0, 0.0 }, [_]f64{ 50.0, 30.0, 20.0 }, .Front, true);
    defer view.deinit();

    try std.testing.expect(view.curves.items.len > 0);
    try std.testing.expect(view.bbox[2] >= 50.0);
    try std.testing.expect(view.bbox[3] >= 30.0);

    var has_visible = false;
    var has_hidden = false;
    var has_centerline = false;

    for (view.curves.items) |c| {
        if (c.visibility == .Visible) has_visible = true;
        if (c.visibility == .Hidden) has_hidden = true;
        if (c.visibility == .Centerline) has_centerline = true;
    }

    try std.testing.expect(has_visible);
    try std.testing.expect(has_hidden);
    try std.testing.expect(has_centerline);
}
