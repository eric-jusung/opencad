const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});
    const strip = b.option(bool, "strip", "Strip debug symbols") orelse true;

    const kernel_mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    const test_step = b.step("test", "Run all CAD kernel unit tests with leak checks");

    const test_files = [_][]const u8{
        "tests/test_brep.zig",
        "tests/test_tessellate.zig",
        "tests/test_c_abi.zig",
        "tests/test_sketch_solver.zig",
        "tests/test_topo_invariants.zig",
        "tests/test_nurbs.zig",
        "tests/test_ssi.zig",
        "tests/test_primitives_ops.zig",
        "tests/test_booleans.zig",
        "tests/test_assembly_solver.zig",
        "tests/test_adversarial_fuzz.zig",
        "tests/test_wave7_manufacturing.zig",
        "tests/test_wave8_fea_flexure.zig",
        "tests/test_wave9_implicit.zig",
        "tests/test_wave10_pipeline.zig",
        "tests/test_wave13_features.zig",
        "tests/test_constraint_solver.zig",
        "tests/test_wave16_math_pipeline.zig",
        "tests/test_cdml_repeat.zig",
        "tests/test_cdml_if.zig",
        "tests/test_cdml_for.zig",
        "tests/test_hlr_section.zig",
        "tests/test_op_thread.zig",
        "tests/test_cdml_svg.zig",
        "tests/test_cdml_while.zig",
        "tests/test_cdml_dxf.zig",
        "tests/test_hlr_project.zig",
        "tests/test_hlr_auxiliary.zig",
        "tests/test_hlr_detail.zig",
        "tests/test_op_hole.zig",
        "tests/test_op_split.zig",
        "tests/test_sketch_pattern.zig",
        "tests/test_sketch_offset.zig",
        "tests/test_sketch_trim.zig",
        "tests/test_sketch_boolean.zig",
        "tests/test_op_extrude_wire.zig",
        "tests/test_op_revolve_wire.zig",
        "tests/test_op_sweep_wire.zig",
        "tests/test_op_loft.zig",
        "tests/test_sketch3d_dof.zig",
        "tests/test_dag_extrude.zig",
        "tests/test_dag_revolve.zig",
        "tests/test_dag_boolean.zig",
        "tests/test_dag_split.zig",
        "tests/test_dag_hole.zig",
        "tests/test_dag_thread.zig",
        "tests/test_dag_fillet.zig",
        "tests/test_dag_chamfer.zig",
        "tests/test_dag_shell.zig",
        "tests/test_dag_draft.zig",
        "tests/test_dag_datum.zig",
        "tests/test_dag_datum_axis.zig",
        "tests/test_dag_empty.zig",
        "tests/test_dag_bool_mode.zig",
        "tests/test_dag_revolve_bool.zig",
        "tests/test_dag_sketch.zig",
        "tests/test_dag_datum_angle.zig",
        "tests/test_dag_datum_midplane.zig",
        "tests/test_dag_datum_tangent.zig",
        "tests/test_dag_revolve_sketch.zig",
    };

    inline for (test_files) |test_path| {
        const test_mod = b.createModule(.{
            .root_source_file = b.path(test_path),
            .target = target,
            .optimize = optimize,
        });
        test_mod.addImport("cad_kernel", kernel_mod);

        const t = b.addTest(.{
            .root_module = test_mod,
        });
        const run_t = b.addRunArtifact(t);
        test_step.dependOn(&run_t.step);
    }

    const main_test = b.addTest(.{
        .root_module = kernel_mod,
    });
    const run_main_test = b.addRunArtifact(main_test);
    test_step.dependOn(&run_main_test.step);

    // Harden step: Run all test runners with ReleaseSafe (integer bounds, overflow checks enabled)
    const harden_step = b.step("harden", "Run all CAD kernel unit tests compiled in ReleaseSafe mode");

    const kernel_mod_harden = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = .ReleaseSafe,
    });

    inline for (test_files) |test_path| {
        const test_mod_harden = b.createModule(.{
            .root_source_file = b.path(test_path),
            .target = target,
            .optimize = .ReleaseSafe,
        });
        test_mod_harden.addImport("cad_kernel", kernel_mod_harden);

        const t_harden = b.addTest(.{
            .root_module = test_mod_harden,
        });
        const run_t_harden = b.addRunArtifact(t_harden);
        harden_step.dependOn(&run_t_harden.step);
    }

    const main_test_harden = b.addTest(.{
        .root_module = kernel_mod_harden,
    });
    const run_main_test_harden = b.addRunArtifact(main_test_harden);
    harden_step.dependOn(&run_main_test_harden.step);

    // WebAssembly target (wasm32-freestanding)
    var wasm_target_query: std.Target.Query = .{
        .cpu_arch = .wasm32,
        .os_tag = .freestanding,
    };
    const wasm_features = std.Target.wasm.Feature;
    wasm_target_query.cpu_features_add.addFeature(@intFromEnum(wasm_features.atomics));
    wasm_target_query.cpu_features_add.addFeature(@intFromEnum(wasm_features.bulk_memory));
    const wasm_target = b.resolveTargetQuery(wasm_target_query);

    const wasm_targets = [_]struct {
        name: []const u8,
        src: []const u8,
        out_name: []const u8,
    }{
        .{ .name = "cad_kernel", .src = "src/main.zig", .out_name = "cad_kernel.wasm" },
        .{ .name = "cad_core", .src = "src/main.zig", .out_name = "cad_core.wasm" },
    };

    inline for (wasm_targets) |wt| {
        const wasm_mod = b.createModule(.{
            .root_source_file = b.path(wt.src),
            .target = wasm_target,
            .optimize = .ReleaseFast,
            .strip = strip,
        });

        const wasm = b.addExecutable(.{
            .name = wt.name,
            .root_module = wasm_mod,
        });
        wasm.entry = .disabled;
        wasm.rdynamic = true;
        wasm.import_memory = true;
        wasm.export_memory = true;
        wasm.shared_memory = true;
        wasm.global_base = 0x600000;
        wasm.stack_size = 0x0E0000;
        wasm.initial_memory = 128 * 65536;
        wasm.max_memory = 2048 * 65536;

        b.installArtifact(wasm);

        const copy_cmd = b.addSystemCommand(&[_][]const u8{ "cp" });
        copy_cmd.addFileArg(wasm.getEmittedBin());
        copy_cmd.addArg(b.fmt("../web-app/public/{s}", .{wt.out_name}));
        b.getInstallStep().dependOn(&copy_cmd.step);
    }
}
