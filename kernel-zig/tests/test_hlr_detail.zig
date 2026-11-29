const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const box_handle: u64 = 0x00F0002E;

fn installBox() !void {
    var mesh = cad.surface_brep.BRepSolid.init(testing.allocator, 46);
    errdefer mesh.deinit();
    const ox: f64 = 40;
    const verts = [_]cad.surface_brep.Vec3d{
        cad.surface_brep.Vec3d.init(ox, 0, 0),
        cad.surface_brep.Vec3d.init(ox + 10, 0, 0),
        cad.surface_brep.Vec3d.init(ox + 10, 10, 0),
        cad.surface_brep.Vec3d.init(ox, 10, 0),
        cad.surface_brep.Vec3d.init(ox, 0, 4),
        cad.surface_brep.Vec3d.init(ox + 10, 0, 4),
        cad.surface_brep.Vec3d.init(ox + 10, 10, 4),
        cad.surface_brep.Vec3d.init(ox, 10, 4),
    };
    const tris = [_]u32{
        0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7, 0, 1, 5, 0, 5, 4,
        3, 6, 2, 3, 7, 6, 0, 4, 7, 0, 7, 3, 1, 2, 6, 1, 6, 5,
    };
    try mesh.vertices.appendSlice(testing.allocator, &verts);
    try mesh.indices.appendSlice(testing.allocator, &tris);
    try cad.surface_brep.solid_brep_store.put(box_handle, mesh);
}

fn removeBox() void {
    cad.surface_brep.solid_free(box_handle);
    _ = cad.cad_drawing_view_free(null);
}

fn detail(center: [2]f64, radius: f64, scale: f64) !cad.c_abi.CadDrawingView {
    var params = std.mem.zeroes(cad.c_abi.CadDrawingViewParams);
    params.proj_type = .Front;
    var out = std.mem.zeroes(cad.c_abi.CadDrawingView);
    const status = cad.cad_hlr_detail_view(box_handle, &center, radius, scale, &params, &out);
    try testing.expectEqual(cad.CadStatus.Ok, status);
    return out;
}

test "detail view keeps the circle and scales about its center" {
    try installBox();
    defer removeBox();

    // The front outline is the square [40, 50] x [0, 10]. Its edges are 5 mm from (45, 5).
    // Radius 6 reaches them. Scale 2 about that center stretches the 10 mm square to 20 mm
    // and moves the left edge from x = 40 to x = 35.
    const near = try detail(.{ 45, 5 }, 6, 2);
    const near_w = near.view_bbox[2] - near.view_bbox[0];
    const near_h = near.view_bbox[3] - near.view_bbox[1];
    try testing.expect(near.curve_count > 0);
    try testing.expect(near.view_bbox[0] < 38.0);
    try testing.expect(near.view_bbox[0] > 30.0);
    try testing.expect(near_w > 15.0);
    try testing.expect(near_w < 25.0);
    try testing.expect(near_h > 15.0);

    // Radius 3 misses the outline, so the detail is empty. The unfiltered view is not.
    const far = try detail(.{ 45, 5 }, 3, 2);
    try testing.expectEqual(@as(u32, 0), far.curve_count);
}

test "detail view rejects a missing circle" {
    var params = std.mem.zeroes(cad.c_abi.CadDrawingViewParams);
    params.proj_type = .Front;
    var out = std.mem.zeroes(cad.c_abi.CadDrawingView);
    const center = [2]f64{ 0, 0 };
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_hlr_detail_view(0, null, 6, 2, &params, &out));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_hlr_detail_view(0, &center, 0, 2, &params, &out));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_hlr_detail_view(0, &center, 6, 0, &params, &out));
}
