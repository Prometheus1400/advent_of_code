const std = @import("std");

/// Highest day number to look for. Days are discovered by directory, so a new
/// day only needs a `src/bin/dayNN/main.zig` file to show up here.
const max_day = 25;

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // Name of the file embedded by each day (looked up next to that day's
    // main.zig): `zig build day01 -Dinput=sample.txt`.
    const input_file = b.option(
        []const u8,
        "input",
        "File next to dayNN/main.zig to embed as puzzle input (default: input.txt)",
    ) orelse "input.txt";
    const comp_config = b.addOptions();
    comp_config.addOption([]const u8, "input_file", input_file);

    // Shared library, importable from days as `@import("aoc")`.
    const aoc = b.addModule("aoc", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
    });

    const test_step = b.step("test", "Run all tests");
    test_step.dependOn(&b.addRunArtifact(b.addTest(.{ .root_module = aoc })).step);

    // One executable per src/bin/dayNN/main.zig. Each day is its own module
    // rooted in its folder, so `@embedfile` can reach the .txt files beside it.
    // `zig build day05` builds and runs day 5.
    // Re-run this build script when a day folder is added or removed.
    b.dependOnDirectoryContents(b.path("src/bin"));
    var day: u8 = 1;
    while (day <= max_day) : (day += 1) {
        const name = b.fmt("day{d:0>2}", .{day});
        const src = b.fmt("src/bin/{s}/main.zig", .{name});
        b.root.access(b.graph.io, src, .{}) catch continue;

        const exe = b.addExecutable(.{
            .name = name,
            .root_module = b.createModule(.{
                .root_source_file = b.path(src),
                .target = target,
                .optimize = optimize,
                .imports = &.{
                    .{ .name = "aoc", .module = aoc },
                    .{ .name = "comp_config", .module = comp_config.createModule() },
                },
            }),
        });
        b.installArtifact(exe);

        const run = b.addRunArtifact(exe);
        b.step(name, b.fmt("Run {s}", .{name})).dependOn(&run.step);

        const day_tests = b.addRunArtifact(b.addTest(.{ .root_module = exe.root_module }));
        test_step.dependOn(&day_tests.step);
        b.step(b.fmt("test-{s}", .{name}), b.fmt("Test {s}", .{name})).dependOn(&day_tests.step);
    }
}
