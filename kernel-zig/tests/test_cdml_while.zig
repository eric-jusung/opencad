const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

fn resetDocument() void {
    if (cad.cdml.evaluator.active_evaluator) |*ev| ev.deinit();
    cad.cdml.evaluator.active_evaluator = null;
}

const while_xml =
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
    \\    <while id="places" var="i" expr="1.5 - ref(i)" max="8">
    \\      <brep id="box">
    \\        <sweep id="sw_box" sketch="sk_box" cap-ends="true">
    \\          <trajectory>
    \\            <translate x-expr="i * 40" z-expr="10 * v"/>
    \\          </trajectory>
    \\        </sweep>
    \\      </brep>
    \\    </while>
    \\    <assert id="index_restored_low" expr="ref(i) - 6.5" error="loop index was not restored"/>
    \\    <assert id="index_restored_high" expr="7.5 - ref(i)" error="loop index was not restored"/>
    \\    <probe id="box_vol" type="volume" target="box"/>
    \\  </body>
    \\</cdml>
;

test "CDML while stops when the predicate turns negative and restores the index" {
    defer resetDocument();
    try testing.expectEqual(@as(u32, 0), cad.cdml_eval_document(while_xml.ptr, while_xml.len));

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
    // i = 0 and i = 1 run. i = 2 makes 1.5 - i negative, so the surviving box is at x = 40.
    try testing.expect(min_x > 30.0);
    try testing.expect(max_x > 45.0);
    try testing.expect(max_x < 60.0);
}

test "CDML while does not enter a false predicate" {
    defer resetDocument();
    const xml =
        \\<?xml version="1.0" encoding="UTF-8"?>
        \\<cdml version="1.0" units="mm">
        \\  <defs>
        \\    <var id="i" value="0"/>
        \\  </defs>
        \\  <body>
        \\    <while id="skip" var="i" expr="-1" max="4">
        \\      <assert id="must_not_run" expr="-1" error="false while body ran"/>
        \\      <brep id="ghost"/>
        \\    </while>
        \\  </body>
        \\</cdml>
    ;
    try testing.expectEqual(@as(u32, 0), cad.cdml_eval_document(xml.ptr, xml.len));
    try testing.expect(cad.cdml.evaluator.active_evaluator.?.solids.get("ghost") == null);
}

test "CDML while rejects a missing cap and a cap above 64" {
    defer resetDocument();
    const missing =
        \\<?xml version="1.0" encoding="UTF-8"?>
        \\<cdml version="1.0" units="mm">
        \\  <body>
        \\    <while var="i" expr="1"/>
        \\  </body>
        \\</cdml>
    ;
    try testing.expectEqual(@as(u32, 0x0104), cad.cdml_eval_document(missing.ptr, missing.len));
    resetDocument();
    const huge =
        \\<?xml version="1.0" encoding="UTF-8"?>
        \\<cdml version="1.0" units="mm">
        \\  <body>
        \\    <while var="i" expr="1" max="80"/>
        \\  </body>
        \\</cdml>
    ;
    try testing.expectEqual(@as(u32, 0x0202), cad.cdml_eval_document(huge.ptr, huge.len));
}
