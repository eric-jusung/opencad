const std = @import("std");
const testing = std.testing;
const cad = @import("cad_kernel");

fn resetDocument() void {
    if (cad.cdml.evaluator.active_evaluator) |*ev| ev.deinit();
    cad.cdml.evaluator.active_evaluator = null;
}

const box_prefix =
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
    \\    <probe id="box_vol" type="volume" target="box"/>
    \\  </body>
    \\  <exports>
    \\    <dxf target="box" plane-point="
;

const hit_xml = box_prefix ++ "5 5 5\" plane-normal=\"0 0 1\"/>\n  </exports>\n</cdml>\n";
const miss_xml = box_prefix ++ "0 0 100\" plane-normal=\"0 0 1\"/>\n  </exports>\n</cdml>\n";

test "CDML dxf export draws the section of the document solid" {
    defer resetDocument();
    try testing.expectEqual(@as(u32, 0), cad.cdml_eval_document(hit_xml.ptr, hit_xml.len));
    var box_vol: f64 = 0.0;
    try testing.expectEqual(@as(u32, 0), cad.cdml_get_probe_value("box_vol".ptr, "box_vol".len, &box_vol));
    try testing.expectApproxEqAbs(@as(f64, 1000.0), box_vol, 1.0);

    const dxf = cad.cdml.evaluator.active_evaluator.?.last_dxf orelse return error.MissingDxf;
    try testing.expect(std.mem.indexOf(u8, dxf, "0\nSECTION\n2\nHEADER") != null);
    try testing.expect(std.mem.indexOf(u8, dxf, "0\nEOF\n") != null);
    try testing.expect(std.mem.indexOf(u8, dxf, "0\nLINE\n8\nVISIBLE") != null);
    // The z=5 cut of the 10 mm box is a square whose plane coordinates include -10.
    // A fixed 50x30 projection does not.
    try testing.expect(std.mem.indexOf(u8, dxf, "-10.0000") != null);
    try testing.expect(std.mem.indexOf(u8, dxf, "50.0000") == null);
}

test "CDML dxf export of a missed plane has no section lines" {
    defer resetDocument();
    try testing.expectEqual(@as(u32, 0), cad.cdml_eval_document(miss_xml.ptr, miss_xml.len));
    const dxf = cad.cdml.evaluator.active_evaluator.?.last_dxf orelse return error.MissingDxf;
    try testing.expect(std.mem.indexOf(u8, dxf, "0\nSECTION\n2\nHEADER") != null);
    try testing.expect(std.mem.indexOf(u8, dxf, "0\nEOF\n") != null);
    try testing.expect(std.mem.indexOf(u8, dxf, "0\nLINE\n") == null);
    try testing.expect(std.mem.indexOf(u8, dxf, "-10.0000") == null);
}

test "CDML dxf export rejects a missing target" {
    defer resetDocument();
    const xml =
        \\<?xml version="1.0" encoding="UTF-8"?>
        \\<cdml version="1.0" units="mm">
        \\  <body></body>
        \\  <exports>
        \\    <dxf target="missing" plane-point="0 0 0" plane-normal="0 0 1"/>
        \\  </exports>
        \\</cdml>
    ;
    try testing.expectEqual(@as(u32, 0x0104), cad.cdml_eval_document(xml.ptr, xml.len));
}
