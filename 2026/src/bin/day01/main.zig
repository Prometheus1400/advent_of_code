const std = @import("std");
const Io = std.Io;
const comp_config = @import("comp_config");

/// Embedded at compile time. Pick the file with `zig build dayNN -Dinput=<name>.txt`
/// (default `input.txt`); it is looked up next to this file.
const input = @embedFile(comp_config.input_file);

const FreqVal = struct { usize, u32 };

fn moreFrequent(_: void, a: FreqVal, b: FreqVal) bool {
    if (a[0] != b[0]) return a[0] > b[0];
    return a[1] > b[1];
}

fn part1(allocator: std.mem.Allocator, buf: []const u8) !u64 {
    var iter = std.mem.tokenizeScalar(u8, buf, '\n');

    var val_to_freq = std.AutoHashMap(u32, usize).init(allocator);
    defer val_to_freq.deinit();

    while (iter.next()) |x_str| {
        const x = try std.fmt.parseInt(u32, x_str, 10);
        const res = try val_to_freq.getOrPut(x);
        if (!res.found_existing) {
            res.value_ptr.* = 0;
        }

        try val_to_freq.put(x, val_to_freq.get(x).? + 1);
    }

    var freq_to_val = std.ArrayList(FreqVal).empty;
    errdefer {
        freq_to_val.deinit(allocator);
    }

    var it = val_to_freq.iterator();
    while (it.next()) |entry| {
        try freq_to_val.append(allocator, .{ entry.value_ptr.*, entry.key_ptr.* });
    }

    const slice = try freq_to_val.toOwnedSlice(allocator);
    defer allocator.free(slice);
    std.mem.sort(FreqVal, slice, {}, moreFrequent);

    return slice[0][1] * slice[1][1] * slice[2][1];
}

fn lessFrequent(_: void, a: FreqVal, b: FreqVal) bool {
    if (a[0] != b[0]) return a[0] < b[0];
    return a[1] > b[1];
}

fn part2(allocator: std.mem.Allocator, buf: []const u8) !u64 {
    var iter = std.mem.tokenizeScalar(u8, buf, '\n');

    var val_to_freq = std.AutoHashMap(u32, usize).init(allocator);
    defer val_to_freq.deinit();

    while (iter.next()) |x_str| {
        const x = try std.fmt.parseInt(u32, x_str, 10);
        const res = try val_to_freq.getOrPut(x);
        if (!res.found_existing) {
            res.value_ptr.* = 0;
        }

        try val_to_freq.put(x, val_to_freq.get(x).? + 1);
    }

    var freq_to_val = std.ArrayList(FreqVal).empty;
    errdefer {
        freq_to_val.deinit(allocator);
    }

    var it = val_to_freq.iterator();
    while (it.next()) |entry| {
        try freq_to_val.append(allocator, .{ entry.value_ptr.*, entry.key_ptr.* });
    }

    const slice = try freq_to_val.toOwnedSlice(allocator);
    defer allocator.free(slice);
    std.mem.sort(FreqVal, slice, {}, lessFrequent);

    return slice[0][1] * slice[1][1] * slice[2][1];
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
