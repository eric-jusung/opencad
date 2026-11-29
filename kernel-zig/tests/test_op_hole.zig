const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const box_handle: u64 = 0x00F0002F;

fn installBox() !void {
    var mesh = cad.surface_brep.BRepSolid.init(testing.allocator, 47);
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

fn volumeOf(handle: u64) f64 {
    return cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
}

fn holeOp(kind: cad.c_abi.CadHoleType, cbore_d: f64, cbore_h: f64) cad.c_abi.CadHoleWizardOp {
    var op = std.mem.zeroes(cad.c_abi.CadHoleWizardOp);
    op.hole_type = kind;
    op.diameter = 4;
    op.depth = 5;
    op.cbore_diameter = cbore_d;
    op.cbore_depth = cbore_h;
    op.position = .{ .x = 5, .y = 5, .z = 2 };
    op.normal = .{ .x = 0, .y = 0, .z = 1 };
    return op;
}

test "hole wizard removes a cylinder and a counterbore removes more" {
    try installBox();
    defer cad.surface_brep.solid_free(box_handle);
    const before = volumeOf(box_handle);
    try testing.expectApproxEqAbs(@as(f64, 1000.0), before, 1e-6);

    const simple = holeOp(.Simple, 0, 0);
    var simple_h: u64 = box_handle;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_hole_wizard(box_handle, &simple, &simple_h));
    defer if (simple_h != box_handle) cad.surface_brep.solid_free(simple_h);
    const simple_vol = volumeOf(simple_h);
    // A diameter-4, depth-5 cylinder is about 63 mm³. The pass-through stub stays at 1000.
    try testing.expect(simple_vol < before - 20.0);
    try testing.expect(simple_vol > before - 120.0);

    const bored = holeOp(.Counterbore, 8, 2);
    var bored_h: u64 = box_handle;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_hole_wizard(box_handle, &bored, &bored_h));
    defer if (bored_h != box_handle) cad.surface_brep.solid_free(bored_h);
    const bored_vol = volumeOf(bored_h);
    try testing.expect(bored_vol < simple_vol - 20.0);

    var sunk_op = holeOp(.Countersink, 0, 0);
    sunk_op.csink_diameter = 8;
    sunk_op.csink_angle_deg = 90;
    var sunk_h: u64 = box_handle;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_op_hole_wizard(box_handle, &sunk_op, &sunk_h));
    defer if (sunk_h != box_handle) cad.surface_brep.solid_free(sunk_h);
    try testing.expect(volumeOf(sunk_h) < simple_vol - 10.0);
}

test "hole wizard rejects a zero diameter" {
    var op = std.mem.zeroes(cad.c_abi.CadHoleWizardOp);
    op.diameter = 0;
    op.depth = 5;
    op.normal = .{ .x = 0, .y = 0, .z = 1 };
    var out: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_op_hole_wizard(0, null, &out));
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_op_hole_wizard(0, &op, &out));
}
