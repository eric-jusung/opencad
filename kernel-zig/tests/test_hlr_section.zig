const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const cube_handle: u64 = 0x00F0002A;

fn installCube(a: f64) !void {
    var mesh = cad.surface_brep.BRepSolid.init(testing.allocator, 42);
    errdefer mesh.deinit();
    const verts = [_]cad.surface_brep.Vec3d{
        cad.surface_brep.Vec3d.init(0, 0, 0),
        cad.surface_brep.Vec3d.init(a, 0, 0),
        cad.surface_brep.Vec3d.init(a, a, 0),
        cad.surface_brep.Vec3d.init(0, a, 0),
        cad.surface_brep.Vec3d.init(0, 0, a),
        cad.surface_brep.Vec3d.init(a, 0, a),
        cad.surface_brep.Vec3d.init(a, a, a),
        cad.surface_brep.Vec3d.init(0, a, a),
    };
    const tris = [_]u32{
        0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7, 0, 1, 5, 0, 5, 4,
        3, 6, 2, 3, 7, 6, 0, 4, 7, 0, 7, 3, 1, 2, 6, 1, 6, 5,
    };
    try mesh.vertices.appendSlice(testing.allocator, &verts);
    try mesh.indices.appendSlice(testing.allocator, &tris);
    try cad.surface_brep.solid_brep_store.put(cube_handle, mesh);
}

fn removeCube() void {
    if (cad.surface_brep.solid_brep_store.fetchRemove(cube_handle)) |kv| {
        var mesh = kv.value;
        mesh.deinit();
    }
    _ = cad.cad_drawing_view_free(null);
}

fn cutArea(point: [3]f64, normal: [3]f64) !f64 {
    var params = std.mem.zeroes(cad.c_abi.CadDrawingViewParams);
    var out = std.mem.zeroes(cad.c_abi.CadDrawingView);
    const status = cad.cad_hlr_section_view(cube_handle, &point, &normal, &params, &out);
    try testing.expectEqual(cad.CadStatus.Ok, status);
    return out.section_cut_area;
}

test "section view area follows the cutting plane" {
    try installCube(10);
    defer removeCube();

    const mid = try cutArea(.{ 5, 5, 5 }, .{ 0, 0, 1 });
    try testing.expectApproxEqAbs(@as(f64, 100.0), mid, 1e-4);

    const missed = try cutArea(.{ 0, 0, 100 }, .{ 0, 0, 1 });
    try testing.expectApproxEqAbs(@as(f64, 0.0), missed, 1e-9);

    const diagonal = try cutArea(.{ 5, 5, 5 }, .{ 1, 1, 0 });
    try testing.expectApproxEqAbs(@as(f64, 100.0 * @sqrt(2.0)), diagonal, 1e-3);

    // The ignored-plane stub returns one view for every plane, so these cannot match together.
    try testing.expect(mid != missed);
    try testing.expect(@abs(diagonal - mid) > 10.0);
}

test "section view rejects a missing plane or solid" {
    var params = std.mem.zeroes(cad.c_abi.CadDrawingViewParams);
    var out = std.mem.zeroes(cad.c_abi.CadDrawingView);
    const point = [3]f64{ 0, 0, 0 };
    const normal = [3]f64{ 0, 0, 1 };
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_hlr_section_view(0, null, &normal, &params, &out));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_hlr_section_view(0, &point, null, &params, &out));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_hlr_section_view(0, &point, &normal, &params, &out));
}
