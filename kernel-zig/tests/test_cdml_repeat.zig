const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

fn resetDocument() void {
    if (cad.cdml.evaluator.active_evaluator) |*ev| {
        ev.deinit();
    }
    cad.cdml.evaluator.active_evaluator = null;
}

const pair_xml =
    \\<?xml version="1.0" encoding="UTF-8"?>
    \\<cdml version="1.0" units="mm">
    \\  <body>
    \\    <chart id="c_xy">
    \\      <vars>
    \\        <vec3 id="p0" x="0" y="0" z="0" fixed="true"/>
    \\        <vec3 id="e1" x="1" y="0" z="0" fixed="true"/>
    \\        <vec3 id="e2" x="0" y="1" z="0" fixed="true"/>
    \\      </vars>
    \\    </chart>
    \\    <sketch id="sk_box" chart="c_xy">
    \\      <vars>
    \\        <point2d id="v0" u="0" v="0" fixed="true"/>
    \\        <point2d id="v1" u="10" v="0" fixed="true"/>
    \\        <point2d id="v2" u="10" v="10" fixed="true"/>
    \\        <point2d id="v3" u="0" v="10" fixed="true"/>
    \\      </vars>
    \\      <wire id="w_box" closed="true" role="outer">
    \\        <curve id="e0" degree="1" ctrl="v0 v1" weights="1 1" knots="0 0 1 1"/>
    \\        <curve id="e1" degree="1" ctrl="v1 v2" weights="1 1" knots="0 0 1 1"/>
    \\        <curve id="e2" degree="1" ctrl="v2 v3" weights="1 1" knots="0 0 1 1"/>
    \\        <curve id="e3" degree="1" ctrl="v3 v0" weights="1 1" knots="0 0 1 1"/>
    \\      </wire>
    \\    </sketch>
    \\    <brep id="box">
    \\      <sweep id="sw_box" sketch="sk_box" cap-ends="true">
    \\        <trajectory>
    \\          <translate z-expr="10 * v"/>
    \\        </trajectory>
    \\      </sweep>
    \\    </brep>
    \\    <repeat id="pair" count="2" ref="box">
    \\      <transform>
    \\        <translate x-expr="i * 40" y="0" z="0"/>
    \\      </transform>
    \\    </repeat>
    \\    <probe id="box_vol" type="volume" target="box"/>
    \\    <probe id="pair_vol" type="volume" target="pair"/>
    \\  </body>
    \\  <exports>
    \\    <tessellate target="pair"/>
    \\  </exports>
    \\</cdml>
;

test "CDML repeat expands a translated union and leaves the source solid intact" {
    defer resetDocument();
    const status = cad.cdml_eval_document(pair_xml.ptr, pair_xml.len);
    try testing.expectEqual(@as(u32, 0), status);

    var box_vol: f64 = 0.0;
    var pair_vol: f64 = 0.0;
    try testing.expectEqual(@as(u32, 0), cad.cdml_get_probe_value("box_vol".ptr, "box_vol".len, &box_vol));
    try testing.expectEqual(@as(u32, 0), cad.cdml_get_probe_value("pair_vol".ptr, "pair_vol".len, &pair_vol));

    // 10x10x10 box. Two disjoint copies must add their volumes; the source stays one box.
    try testing.expectApproxEqAbs(@as(f64, 1000.0), box_vol, 1.0);
    try testing.expectApproxEqAbs(@as(f64, 2000.0), pair_vol, 1.0);

    const pair_h = cad.cdml_get_active_solid();
    const mesh = cad.surface_brep.solid_brep_store.getPtr(pair_h) orelse return error.MissingRepeatMesh;
    var min_x: f64 = 1e300;
    var max_x: f64 = -1e300;
    for (mesh.vertices.items) |p| {
        if (p.x < min_x) min_x = p.x;
        if (p.x > max_x) max_x = p.x;
    }
    // i = 0 stays on [0, 10]; i = 1 is translated by 40 onto [40, 50].
    try testing.expect(min_x < 1.0);
    try testing.expect(max_x > 40.0);
    try testing.expect(mesh.verifyTwoManifoldEdges());
}

test "CDML repeat rejects a missing ref solid" {
    defer resetDocument();
    const xml =
        \\<?xml version="1.0" encoding="UTF-8"?>
        \\<cdml version="1.0" units="mm">
        \\  <body>
        \\    <repeat id="missing" count="2" ref="no_such_solid"/>
        \\  </body>
        \\</cdml>
    ;
    try testing.expectEqual(@as(u32, 0x0104), cad.cdml_eval_document(xml.ptr, xml.len));
}
