const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

test "dag datum-only evaluation does not invent a box" {
    _ = cad.cad_kernel_init();
    defer _ = cad.cad_kernel_deinit();

    // A datum records a plane and produces no solid. The old path then built a 2×2×2 box.
    var node = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    node.feature_id = 1;
    node.type = .DatumPlane;
    node.params.datum_plane.normal = .{ .x = 0, .y = 0, .z = 1 };
    var nodes = [_]cad.c_abi.CadFeatureNode{node};
    var handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&nodes, 1, 0, &handle));
    try testing.expectEqual(@as(u64, 0), handle);

    var sketch = std.mem.zeroes(cad.c_abi.CadFeatureNode);
    sketch.feature_id = 2;
    sketch.type = .Sketch;
    var sketches = [_]cad.c_abi.CadFeatureNode{sketch};
    var sketch_handle: u64 = 0;
    try testing.expectEqual(cad.CadStatus.InvalidArguments, cad.cad_dag_evaluate(&sketches, 1, 0, &sketch_handle));
    try testing.expectEqual(@as(u64, 0), sketch_handle);
}
