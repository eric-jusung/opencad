const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const box_handle: u64 = 0x00F0002B;

fn installBox() !void {
    var mesh = cad.surface_brep.BRepSolid.init(testing.allocator, 43);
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
    const center = cad.surface_brep.Vec3d.init(5, 5, 5);
    for (verts) |p| {
        try mesh.normals.append(testing.allocator, p.sub(center).normalize());
    }
    try cad.surface_brep.solid_brep_store.put(box_handle, mesh);
}

fn freeHandle(handle: u64) void {
    cad.surface_brep.solid_free(handle);
}

test "helical thread removes material from a solid" {
    try installBox();
    defer freeHandle(box_handle);

    const before = cad.tess_export.getSolidMesh(box_handle).?.computeEnclosedVolume();
    try testing.expectApproxEqAbs(@as(f64, 1000.0), before, 1e-6);

    var op = std.mem.zeroes(cad.c_abi.CadThreadOp);
    op.nominal_diameter = 4.0;
    op.pitch = 2.0;
    op.length = 8.0;
    op.is_modeled = 1;
    op.is_internal = 1;
    op.axis_origin = .{ .x = 5, .y = 5, .z = 1 };
    op.axis_direction = .{ .x = 0, .y = 0, .z = 1 };

    var out_handle: u64 = box_handle;
    const status = cad.cad_op_thread(box_handle, &op, &out_handle);
    try testing.expectEqual(cad.CadStatus.Ok, status);
    defer if (out_handle != box_handle) freeHandle(out_handle);

    const after_mesh = cad.tess_export.getSolidMesh(out_handle) orelse return error.MissingMesh;
    const after = after_mesh.computeEnclosedVolume();
    // The pass-through stub keeps the 1000 mm^3 box. A helical groove has to remove material.
    try testing.expect(after < before - 1.0);
}
