const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const box_handle: u64 = 0x00F0002C;

fn installBox(ox: f64, oy: f64, oz: f64, sx: f64, sy: f64, sz: f64) !void {
    var mesh = cad.surface_brep.BRepSolid.init(testing.allocator, 44);
    errdefer mesh.deinit();
    const verts = [_]cad.surface_brep.Vec3d{
        cad.surface_brep.Vec3d.init(ox, oy, oz),
        cad.surface_brep.Vec3d.init(ox + sx, oy, oz),
        cad.surface_brep.Vec3d.init(ox + sx, oy + sy, oz),
        cad.surface_brep.Vec3d.init(ox, oy + sy, oz),
        cad.surface_brep.Vec3d.init(ox, oy, oz + sz),
        cad.surface_brep.Vec3d.init(ox + sx, oy, oz + sz),
        cad.surface_brep.Vec3d.init(ox + sx, oy + sy, oz + sz),
        cad.surface_brep.Vec3d.init(ox, oy + sy, oz + sz),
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

fn project(kind: cad.c_abi.CadProjectionType) !cad.c_abi.CadDrawingView {
    var params = std.mem.zeroes(cad.c_abi.CadDrawingViewParams);
    params.proj_type = kind;
    var out = std.mem.zeroes(cad.c_abi.CadDrawingView);
    const status = cad.cad_hlr_project_view(box_handle, &params, &out);
    try testing.expectEqual(cad.CadStatus.Ok, status);
    try testing.expect(out.curve_count > 0);
    return out;
}

test "projection follows the solid instead of a fixed box" {
    try installBox(40, 0, 0, 10, 10, 4);
    defer removeBox();

    const front = try project(.Front);
    const front_w = front.view_bbox[2] - front.view_bbox[0];
    const front_h = front.view_bbox[3] - front.view_bbox[1];
    // The box occupies x = [40, 50] and y = [0, 10]. The fixed 50x30 view starts at 0 and is 30 tall.
    try testing.expect(front.view_bbox[0] > 30.0);
    try testing.expect(front_w < 15.0);
    try testing.expect(front_w > 8.0);
    try testing.expect(front_h < 15.0);
    try testing.expect(front_h > 8.0);

    const top = try project(.Top);
    const top_w = top.view_bbox[2] - top.view_bbox[0];
    const top_h = top.view_bbox[3] - top.view_bbox[1];
    // Top view shows the 4 mm thickness. The fixed box is 20 deep.
    try testing.expect(top.view_bbox[0] > 30.0);
    try testing.expect(top_w < 15.0);
    try testing.expect(top_h < 6.0);
    try testing.expect(top_h > 2.0);
}

test "projection rejects a missing solid" {
    var params = std.mem.zeroes(cad.c_abi.CadDrawingViewParams);
    params.proj_type = .Front;
    var out = std.mem.zeroes(cad.c_abi.CadDrawingView);
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_hlr_project_view(0, &params, &out));
}
