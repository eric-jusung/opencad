const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

fn extrudeNode(id: u32) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Extrude;
    node.params.extrude = .{
        .distance = 10,
        .direction = .{ .x = 0, .y = 0, .z = 1 },
        .symmetric = 0,
    };
    return node;
}

fn shellNode(id: u32, parent: u32, thickness: f64, inward: u8) cad.c_abi.CadFeatureNode {
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = id;
    node.type = .Shell;
    node.parent_count = 1;
    node.parent_ids[0] = parent;
    node.params.shell.thickness = thickness;
    node.params.shell.is_inward = inward;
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

fn nearest(handle: u64, x: f64, y: f64, z: f64) f64 {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    const target = cad.surface_brep.Vec3d.init(x, y, z);
    var best: f64 = 1e300;
    for (mesh.vertices.items) |p| best = @min(best, p.dist(target));
    return best;
}

fn volumeOf(handle: u64) f64 {
    return cad.tess_export.getSolidMesh(handle).?.computeEnclosedVolume();
}

test "dag shell hollows the parent by the wall thickness" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The solid bar is 40 mm³. An inward wall of 0.3 mm leaves the outer corner
    // and adds an inner corner at (0.3, -1.7, 0.3). The old shell node did neither.
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        shellNode(2, 1, 0.3, 1),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    const volume = volumeOf(handle);
    try testing.expect(volume > 15 and volume < 30);
    try testing.expect(nearest(handle, 0, -2, 0) < 0.02);
    try testing.expect(nearest(handle, 0.3, -1.7, 0.3) < 0.02);

    var thicker = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(3),
        shellNode(4, 3, 0.5, 1),
    };
    var thick: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&thicker, 2, 1, &thick));
    const thick_volume = volumeOf(thick);
    try testing.expect(thick_volume > volume);
    try testing.expect(thick_volume < 38);

    var grown = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(5),
        shellNode(6, 5, 0.3, 0),
    };
    var outer: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&grown, 2, 1, &outer));
    const outer_volume = volumeOf(outer);
    try testing.expect(outer_volume > volume and outer_volume < 40);
    try testing.expect(nearest(outer, -0.3, -2.3, -0.3) < 0.02);
}

test "dag shell rejects a thickness that consumes the solid" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        shellNode(2, 1, 0, 1),
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));

    nodes[1].params.shell.thickness = 2;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
}

fn topCapCount(handle: u64) usize {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var count: usize = 0;
    var t: usize = 0;
    while (t + 2 < mesh.indices.items.len) : (t += 3) {
        const a = mesh.vertices.items[mesh.indices.items[t]];
        const b = mesh.vertices.items[mesh.indices.items[t + 1]];
        const c = mesh.vertices.items[mesh.indices.items[t + 2]];
        if (a.z > 9.9 and b.z > 9.9 and c.z > 9.9) count += 1;
    }
    return count;
}

test "dag shell opens the face nearest +Z" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // open_face_count drops the cap whose normal is closest to +Z. The side walls
    // still meet at (0, -2, 10). A closed shell keeps a triangle on z = 10.
    var open = shellNode(2, 1, 0.3, 1);
    open.params.shell.open_face_count = 1;
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        open,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expectEqual(@as(usize, 0), topCapCount(handle));
    try testing.expect(nearest(handle, 0, -2, 10) < 0.02);
}

fn bottomCapCount(handle: u64) usize {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var count: usize = 0;
    var t: usize = 0;
    while (t + 2 < mesh.indices.items.len) : (t += 3) {
        const a = mesh.vertices.items[mesh.indices.items[t]];
        const b = mesh.vertices.items[mesh.indices.items[t + 1]];
        const c = mesh.vertices.items[mesh.indices.items[t + 2]];
        if (a.z < 0.1 and b.z < 0.1 and c.z < 0.1) count += 1;
    }
    return count;
}

test "dag shell opens the face nearest -Z" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // A non-zero id drops the bottom. Opening +Z drops the top and keeps the bottom.
    var open = shellNode(2, 1, 0.3, 1);
    open.params.shell.open_face_count = 1;
    open.params.shell.open_face_ids[0] = .{ .raw = 1 };
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        open,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expectEqual(@as(usize, 0), bottomCapCount(handle));
    try testing.expect(topCapCount(handle) > 0);
}

fn openingRimCount(handle: u64) usize {
    const mesh = cad.tess_export.getSolidMesh(handle).?;
    var count: usize = 0;
    var t: usize = 0;
    while (t + 2 < mesh.indices.items.len) : (t += 3) {
        const zs = [_]f64{
            mesh.vertices.items[mesh.indices.items[t]].z,
            mesh.vertices.items[mesh.indices.items[t + 1]].z,
            mesh.vertices.items[mesh.indices.items[t + 2]].z,
        };
        var outer = false;
        var inner = false;
        for (zs) |z| {
            if (z > 9.9) outer = true;
            if (z > 9.6 and z < 9.8) inner = true;
        }
        if (outer and inner) count += 1;
    }
    return count;
}

test "dag open shell connects the outer and inner loops" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();
    defer releaseBrepSolids();

    // The rim joins z = 10 to the inner edge at z = 9.7. Caps alone never do that.
    var open = shellNode(2, 1, 0.3, 1);
    open.params.shell.open_face_count = 1;
    var nodes = [_]cad.c_abi.CadFeatureNode{
        extrudeNode(1),
        open,
    };
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.Ok, cad.cad_dag_evaluate(&nodes, 2, 1, &handle));
    try testing.expect(openingRimCount(handle) > 0);
    try testing.expectEqual(@as(usize, 0), topCapCount(handle));
}
