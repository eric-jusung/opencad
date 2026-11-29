const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const box_handle: u64 = 0x00F0002D;

fn installBox() !void {
    var mesh = cad.surface_brep.BRepSolid.init(testing.allocator, 45);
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

fn auxiliary(normal: [3]f64) !cad.c_abi.CadDrawingView {
    var params = std.mem.zeroes(cad.c_abi.CadDrawingViewParams);
    var out = std.mem.zeroes(cad.c_abi.CadDrawingView);
    const status = cad.cad_hlr_auxiliary_view(box_handle, &normal, &params, &out);
    try testing.expectEqual(cad.CadStatus.Ok, status);
    try testing.expect(out.curve_count > 0);
    return out;
}

test "auxiliary view follows the supplied direction" {
    try installBox();
    defer removeBox();

    // Looking along +X hides the x = 40 offset. The drawing is the 10 by 4 YZ face.
    const along_x = try auxiliary(.{ 1, 0, 0 });
    const x_h = along_x.view_bbox[3] - along_x.view_bbox[1];
    try testing.expect(along_x.view_bbox[0] < 5.0);
    try testing.expect(along_x.view_bbox[2] < 15.0);
    try testing.expect(x_h < 6.0);
    try testing.expect(x_h > 2.0);

    // Looking along +Z shows the XY face, so the drawing is 10 by 10 and starts past x = 30.
    const along_z = try auxiliary(.{ 0, 0, 1 });
    const z_h = along_z.view_bbox[3] - along_z.view_bbox[1];
    try testing.expect(along_z.view_bbox[1] > 30.0);
    try testing.expect(z_h > 8.0);
    try testing.expect(z_h < 15.0);
}

test "auxiliary view rejects a zero direction" {
    var params = std.mem.zeroes(cad.c_abi.CadDrawingViewParams);
    var out = std.mem.zeroes(cad.c_abi.CadDrawingView);
    const zero = [3]f64{ 0, 0, 0 };
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_hlr_auxiliary_view(0, null, &params, &out));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_hlr_auxiliary_view(0, &zero, &params, &out));
}
