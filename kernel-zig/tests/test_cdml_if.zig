const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

fn resetDocument() void {
    if (cad.cdml.evaluator.active_evaluator) |*ev| {
        ev.deinit();
    }
    cad.cdml.evaluator.active_evaluator = null;
}

const conditional_xml =
    \\<?xml version="1.0" encoding="UTF-8"?>
    \\<cdml version="1.0" units="mm">
    \\  <defs>
    \\    <var id="show_box" value="1"/>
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
    \\    <if id="keep" expr="ref(show_box) - 0.5">
    \\      <brep id="box">
    \\        <sweep id="sw_box" sketch="sk_box" cap-ends="true">
    \\          <trajectory>
    \\            <translate z-expr="10 * v"/>
    \\          </trajectory>
    \\        </sweep>
    \\      </brep>
    \\      <else>
    \\        <assert id="else_of_true" expr="-1" error="else ran on a true if"/>
    \\      </else>
    \\    </if>
    \\    <if id="drop" expr="-1">
    \\      <assert id="false_branch" expr="-1" error="false if branch ran"/>
    \\      <brep id="ghost" region="missing_region"/>
    \\      <else>
    \\        <probe id="box_vol" type="volume" target="box"/>
    \\      </else>
    \\    </if>
    \\  </body>
    \\</cdml>
;

test "CDML if keeps a non-negative branch and skips a negative branch" {
    defer resetDocument();
    const status = cad.cdml_eval_document(conditional_xml.ptr, conditional_xml.len);
    try testing.expectEqual(@as(u32, 0), status);

    const ev = &cad.cdml.evaluator.active_evaluator.?;
    try testing.expect(ev.solids.get("box") != null);
    try testing.expect(ev.solids.get("ghost") == null);

    var box_vol: f64 = 0.0;
    try testing.expectEqual(@as(u32, 0), cad.cdml_get_probe_value("box_vol".ptr, "box_vol".len, &box_vol));
    try testing.expectApproxEqAbs(@as(f64, 1000.0), box_vol, 1.0);
}

test "CDML if rejects a missing expr" {
    defer resetDocument();
    const xml =
        \\<?xml version="1.0" encoding="UTF-8"?>
        \\<cdml version="1.0" units="mm">
        \\  <body>
        \\    <if id="bare"/>
        \\  </body>
        \\</cdml>
    ;
    try testing.expectEqual(@as(u32, 0x0104), cad.cdml_eval_document(xml.ptr, xml.len));
}
