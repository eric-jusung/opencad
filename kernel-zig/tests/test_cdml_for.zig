const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

fn resetDocument() void {
    if (cad.cdml.evaluator.active_evaluator) |*ev| {
        ev.deinit();
    }
    cad.cdml.evaluator.active_evaluator = null;
}

const for_xml =
    \\<?xml version="1.0" encoding="UTF-8"?>
    \\<cdml version="1.0" units="mm">
    \\  <defs>
    \\    <var id="i" value="7"/>
    \\  </defs>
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
    \\    <for id="places" var="i" from="0" to="1">
    \\      <brep id="box">
    \\        <sweep id="sw_box" sketch="sk_box" cap-ends="true">
    \\          <trajectory>
    \\            <translate x-expr="i * 40" z-expr="10 * v"/>
    \\          </trajectory>
    \\        </sweep>
    \\      </brep>
    \\    </for>
    \\    <assert id="index_restored_low" expr="ref(i) - 6.5" error="loop index was not restored"/>
    \\    <assert id="index_restored_high" expr="7.5 - ref(i)" error="loop index was not restored"/>
    \\    <probe id="box_vol" type="volume" target="box"/>
    \\  </body>
    \\</cdml>
;

test "CDML for repeats children on an inclusive range and restores the index" {
    defer resetDocument();
    const status = cad.cdml_eval_document(for_xml.ptr, for_xml.len);
    try testing.expectEqual(@as(u32, 0), status);

    var box_vol: f64 = 0.0;
    try testing.expectEqual(@as(u32, 0), cad.cdml_get_probe_value("box_vol".ptr, "box_vol".len, &box_vol));
    try testing.expectApproxEqAbs(@as(f64, 1000.0), box_vol, 1.0);

    const box_h = cad.cdml.evaluator.active_evaluator.?.solids.get("box") orelse return error.MissingBox;
    const mesh = cad.surface_brep.solid_brep_store.getPtr(box_h) orelse return error.MissingMesh;
    var min_x: f64 = 1e300;
    var max_x: f64 = -1e300;
    for (mesh.vertices.items) |p| {
        if (p.x < min_x) min_x = p.x;
        if (p.x > max_x) max_x = p.x;
    }
    // Last inclusive index is 1, so the box sits on [40, 50], not [0, 10].
    try testing.expect(min_x > 30.0);
    try testing.expect(max_x > 45.0);
}

test "CDML for rejects a range above 64 steps" {
    defer resetDocument();
    const xml =
        \\<?xml version="1.0" encoding="UTF-8"?>
        \\<cdml version="1.0" units="mm">
        \\  <body>
        \\    <for id="too_wide" var="k" from="0" to="80"/>
        \\  </body>
        \\</cdml>
    ;
    try testing.expectEqual(@as(u32, 0x0202), cad.cdml_eval_document(xml.ptr, xml.len));
}
