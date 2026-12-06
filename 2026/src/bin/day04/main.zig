const std = @import("std");
const Io = std.Io;
const comp_config = @import("comp_config");

/// Embedded at compile time. Pick the file with `zig build dayNN -Dinput=<name>.txt`
/// (default `input.txt`); it is looked up next to this file.
const input = @embedFile(comp_config.input_file);

const print = std.debug.print;

fn checkSize(barcode: []const u8, size: usize) bool {
    var success = true;
    check: for (0..barcode.len) |i| {
        const start = barcode[i];
        if (start == '?') {
            continue;
        }
        var j = i + size;
        while (j < barcode.len) : (j += size) {
            if (barcode[j] == '?') {
                continue;
            }
            if (barcode[j] != start) {
                success = false;
                break :check;
            }
        }
    }
    return success;
}

fn part1(allocator: std.mem.Allocator, buf: []const u8) !u64 {
    _ = allocator;
    var res: u64 = 0;
    var barcode_it = std.mem.splitAny(u8, std.mem.trimEnd(u8, buf, "\n"), "\n");
    while (barcode_it.next()) |barcode| {
        for (1..barcode.len + 1) |num_instructions| {
            if (checkSize(barcode, num_instructions)) {
                res += num_instructions;
                break;
            }
        }
    }
    return res;
}

fn part2(allocator: std.mem.Allocator, buf: []const u8) !u64 {
    const barcode = try std.mem.replaceOwned(u8, allocator, buf, "\n", "");
    defer allocator.free(barcode);

    for (1..barcode.len + 1) |num_instructions| {
        if (checkSize(barcode, num_instructions)) {
            return num_instructions;
        }
    }
    return error.NoSolutionFound;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const gpa = init.gpa;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const out = &stdout_file_writer.interface;

    try out.print("Part 1: {d}\n", .{try part1(gpa, input)});
    try out.print("Part 2: {d}\n", .{try part2(gpa, input)});
    try out.flush();
}
