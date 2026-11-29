const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

fn constraint(kind: cad.c_abi.CadSketch3DConstraintType) cad.c_abi.CadSketchConstraint3D {
    return .{
        .id = 1,
        .type = kind,
        .entity1_id = 1,
        .entity2_id = 0,
        .parameter_value = 0,
        .plane_normal = .{ 0, 0, 1 },
        .is_driving = 1,
    };
}

test "3D sketch dof counts equations by constraint type" {
    const along_x = [_]cad.c_abi.CadSketchConstraint3D{constraint(.AlongX)};
    var dof: u32 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch3d_get_dof(1, null, 0, null, 0, null, 0, &along_x, 1, &dof));
    // One point has 3 coordinates. AlongX removes y and z, so 1 remains.
    // Counting every constraint as one equation leaves 2.
    try testing.expectEqual(@as(u32, 1), dof);

    const distance = [_]cad.c_abi.CadSketchConstraint3D{constraint(.Distance)};
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch3d_get_dof(1, null, 0, null, 0, null, 0, &distance, 1, &dof));
    try testing.expectEqual(@as(u32, 2), dof);

    const plane = [_]cad.c_abi.CadSketchConstraint3D{constraint(.OnPlane)};
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_sketch3d_get_dof(1, null, 0, null, 0, null, 0, &plane, 1, &dof));
    try testing.expectEqual(@as(u32, 2), dof);
}

test "3D sketch dof rejects a missing output" {
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_sketch3d_get_dof(1, null, 0, null, 0, null, 0, null, 0, null));
}
