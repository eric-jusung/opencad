const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const box_handle: u64 = 0x00F00030;

fn installBox() !void {
    var mesh = cad.surface_brep.BRepSolid.init(testing.allocator, 48);
    errdefer mesh.deinit();
    const verts = [_]cad.surface_brep.Vec3d{
        cad.surface_brep.Vec3d.init(0, 0, 0),
        cad.surface_brep.Vec3d.init(10, 0, 0),
        cad.surface_brep.Vec3d.init(10, 10, 0),
        cad.surface_brep.Vec3d.init(0, 10, 0),
        cad.surface_brep.Vec3d.init(0, 0, 10),
        cad.surface_brep.Vec3d.init(10, 0, 10),
        cad.surface_brep.Vec3d.init(10, 10, 10),
        cad.surface_brep.Vec3d.init(0, 10, 10),
    };
    const tris = [_]u32{
        0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7, 0, 1, 5, 0, 5, 4,
        3, 6, 2, 3, 7, 6, 0, 4, 7, 0, 7, 3, 1, 2, 6, 1, 6, 5,
    };
    try mesh.vertices.appendSlice(testing.allocator, &verts);
    try mesh.indices.appendSlice(testing.allocator, &tris);
    try cad.surface_brep.solid_brep_store.put(box_handle, mesh);
}

fn volumeOf(handle: u64) f64 {
    return cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
}

test "split body cuts a box into two half-spaces" {
    try installBox();
    defer cad.surface_brep.solid_free(box_handle);
    const before = volumeOf(box_handle);
    try testing.expectApproxEqAbs(@as(f64, 1000.0), before, 1e-6);

    const point = [3]f64{ 5, 5, 5 };
    const normal = [3]f64{ 0, 0, 1 };
    var pos: u64 = box_handle;
    var neg: u64 = box_handle;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_split_body(box_handle, &point, &normal, &pos, &neg));
    defer cad.surface_brep.solid_free(pos);
    defer cad.surface_brep.solid_free(neg);

    // The stub writes the same handle, still 1000 mm³, to both outputs.
    try testing.expect(pos != neg);
    try testing.expect(pos != box_handle);
    try testing.expect(neg != box_handle);
    const pos_vol = volumeOf(pos);
    const neg_vol = volumeOf(neg);
    try testing.expect(pos_vol > 400.0 and pos_vol < 600.0);
    try testing.expect(neg_vol > 400.0 and neg_vol < 600.0);
    try testing.expectApproxEqAbs(before, pos_vol + neg_vol, 20.0);

    const above = [3]f64{ 0, 0, 100 };
    var miss_pos: u64 = 0;
    var miss_neg: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_split_body(box_handle, &above, &normal, &miss_pos, &miss_neg));
    defer cad.surface_brep.solid_free(miss_pos);
    defer cad.surface_brep.solid_free(miss_neg);
    try testing.expect(volumeOf(miss_pos) < 1.0);
    try testing.expectApproxEqAbs(before, volumeOf(miss_neg), 1.0);
}

test "split body rejects a zero normal" {
    var pos: u64 = 1;
    var neg: u64 = 1;
    const point = [3]f64{ 0, 0, 0 };
    const zero = [3]f64{ 0, 0, 0 };
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_op_split_body(0, null, &zero, &pos, &neg));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_op_split_body(0, &point, &zero, &pos, &neg));
}
