const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

const Span = struct { lo: f64, hi: f64 };

fn axisNode(id: u32, x: f32, y: f32, z: f32, dx: f32, dy: f32, dz: f32) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .DatumAxis;
    node.params.datum_axis.point = .{ .x = x, .y = y, .z = z };
    node.params.datum_axis.direction = .{ .x = dx, .y = dy, .z = dz };
    return node;
}

fn revolveOnAxis(id: u32, axis_id: u32) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Revolve;
    node.parent_count = 1;
    node.parent_ids[0] = axis_id;
    node.params.revolve.angle_rad = std.math.tau;
    return node;
}

fn releaseBrepSolids() void {
    var keys: [16]u64 = undefined;
    var n: usize = 0;
    var it = cad.surface_brep.solid_brep_store.keyIterator();
    while (it.next()) |key| {
        if (n == keys.len) break;
        keys[n] = key.*;
        n += 1;
    }
    for (keys[0..n]) |handle| _ = cad.cad_solid_release(handle);
}

fn span(handle: u64, axis: u8) Span {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var lo: f64 = 1e300;
    var hi: f64 = -1e300;
    for (mesh.vertices.items) |p| {
        const v = switch (axis) {
            0 => p.x,
            1 => p.y,
            else => p.z,
        };
        lo = @min(lo, v);
        hi = @max(hi, v);
    }
    return Span{ .lo = lo, .hi = hi };
}

fn maxRadial(handle: u64) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var radial: f64 = 0;
    for (mesh.vertices.items) |p| radial = @max(radial, @sqrt(p.x * p.x + p.y * p.y));
    return radial;
}

test "dag revolve uses a datum axis" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The profile runs from height -2 to 2. An axis through z = 10 stands from z = 8 to 12.
    // A revolve that ignored the datum rejected the zero axis.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        axisNode(1, 0, 0, 10, 0, 0, 1),
        revolveOnAxis(2, 1),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    const z = span(handle, 2);
    try testing.expect(z.lo > 7 and z.hi < 13);
    try testing.expectApproxEqAbs(@as(f64, 4), z.hi - z.lo, 1e-6);
    try testing.expect(maxRadial(handle) > 7);

    var side = [_]cad.c_abi.CadFeatureNode{
        axisNode(3, 0, 0, 0, 1, 0, 0),
        revolveOnAxis(4, 3),
    };
    var along_x: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&side, 2, 1, &along_x));
    const x = span(along_x, 0);
    const y = span(along_x, 1);
    try testing.expectApproxEqAbs(@as(f64, 4), x.hi - x.lo, 1e-6);
    try testing.expect(y.hi - y.lo > 14);
}

test "dag revolve rejects a missing datum axis" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var node = [_]cad.c_abi.CadFeatureNode{revolveOnAxis(2, 1)};
    node[0].parent_count = 0;
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&node, 1, 0, &handle));

    var zero = [_]cad.c_abi.CadFeatureNode{axisNode(1, 0, 0, 0, 0, 0, 0)};
    var ignored: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&zero, 1, 0, &ignored));
}
