const std = @import("std");
const Io = std.Io;
const comp_config = @import("comp_config");

/// Embedded at compile time. Pick the file with `zig build dayNN -Dinput=<name>.txt`
/// (default `input.txt`); it is looked up next to this file.
const input = @embedFile(comp_config.input_file);

const Button = union(enum) {
    append: u8,
    mul: u8,
    div: u8,
    replace: struct { target: []const u8, replace_with: []const u8 },
    oct,
    bksp,

    fn apply(self: @This(), allocator: std.mem.Allocator, display: u64) !u64 {
        switch (self) {
            .append => |x| {
                return display * 10 + x;
            },
            .mul => |x| {
                return display * x;
            },
            .div => |x| {
                return display / x;
            },
            .replace => |entry| {
                const str_display = try std.fmt.allocPrint(allocator, "{d}", .{display});
                defer allocator.free(str_display);
                const str_replaced_display = try std.mem.replaceOwned(u8, allocator, str_display, entry.target, entry.replace_with);
                defer allocator.free(str_replaced_display);
                return std.fmt.parseInt(u64, str_replaced_display, 10);
            },
            .oct => {
                const str_display = try std.fmt.allocPrint(allocator, "{o}", .{display});
                defer allocator.free(str_display);
                return try std.fmt.parseInt(u64, str_display, 10);
            },
            .bksp => {
                return display / 10;
            },
        }
    }
};

fn dfs_part1(
    allocator: std.mem.Allocator,
    cur: u64,
    buttons: []const Button,
    depth: usize,
    seen: *std.AutoHashMap(u64, void),
    opts: struct { max_depth: usize = 3 },
) !u64 {
    if (depth == opts.max_depth) {
        if (seen.contains(cur)) {
            return 0;
        }
        try seen.put(cur, undefined);
        return cur;
    }

    var res: u64 = 0;
    for (buttons) |button| {
        res += try dfs_part1(allocator, try button.apply(allocator, cur), buttons, depth + 1, seen, opts);
    }

    return res;
}

fn dfs_part2(
    allocator: std.mem.Allocator,
    cur: u64,
    buttons: []const Button,
    depth: usize,
    seen: *std.AutoHashMap(u64, void),
) !u64 {
    if (cur >= 10000 or seen.contains(cur)) {
        return 0;
    }
    try seen.put(cur, undefined);

    var res: u64 = cur;
    for (buttons) |button| {
        res += try dfs_part2(allocator, try button.apply(allocator, cur), buttons, depth + 1, seen);
    }

    return res;
}

fn part1(allocator: std.mem.Allocator, buf: []const u8) !u64 {
    const trimmed = std.mem.trimEnd(u8, buf, "\n");

    var buttons: std.ArrayList(Button) = .empty;
    defer buttons.deinit(allocator);
    var button_it = std.mem.splitAny(u8, trimmed, " ");
    while (button_it.next()) |raw_button| {
        const vals = std.mem.trim(u8, raw_button, " []");
        if (std.mem.startsWith(u8, vals, "o")) {
            try buttons.append(allocator, .oct);
        } else if (std.mem.startsWith(u8, vals, "b")) {
            try buttons.append(allocator, .bksp);
        } else if (std.mem.containsAtLeast(u8, vals, 1, "*")) {
            const x = try std.fmt.parseInt(u8, std.mem.trim(u8, vals, "*"), 10);
            try buttons.append(allocator, .{ .mul = x });
        } else if (std.mem.containsAtLeast(u8, vals, 1, "/")) {
            const x = try std.fmt.parseInt(u8, std.mem.trim(u8, vals, "/"), 10);
            try buttons.append(allocator, .{ .div = x });
        } else if (std.mem.containsAtLeast(u8, vals, 1, "->")) {
            var split_it = std.mem.splitSequence(u8, vals, "->");
            const target = split_it.next().?;
            const replace_with = split_it.next().?;
            try buttons.append(allocator, .{
                .replace = .{
                    .target = target,
                    .replace_with = replace_with,
                },
            });
        } else {
            const x = try std.fmt.parseInt(u8, vals, 10);
            try buttons.append(allocator, .{ .append = x });
        }
    }

    var seen: std.AutoHashMap(u64, void) = .init(allocator);
    defer seen.deinit();

    return try dfs_part1(allocator, 0, buttons.items, 0, &seen, .{});
}

fn part2(allocator: std.mem.Allocator, buf: []const u8) !u64 {
    const trimmed = std.mem.trimEnd(u8, buf, "\n");

    var buttons: std.ArrayList(Button) = .empty;
    defer buttons.deinit(allocator);
    var button_it = std.mem.splitAny(u8, trimmed, " ");
    while (button_it.next()) |raw_button| {
        const vals = std.mem.trim(u8, raw_button, " []");
        if (std.mem.startsWith(u8, vals, "o")) {
            try buttons.append(allocator, .oct);
        } else if (std.mem.startsWith(u8, vals, "b")) {
            try buttons.append(allocator, .bksp);
        } else if (std.mem.containsAtLeast(u8, vals, 1, "*")) {
            const x = try std.fmt.parseInt(u8, std.mem.trim(u8, vals, "*"), 10);
            try buttons.append(allocator, .{ .mul = x });
        } else if (std.mem.containsAtLeast(u8, vals, 1, "/")) {
            const x = try std.fmt.parseInt(u8, std.mem.trim(u8, vals, "/"), 10);
            try buttons.append(allocator, .{ .div = x });
        } else if (std.mem.containsAtLeast(u8, vals, 1, "->")) {
            var split_it = std.mem.splitSequence(u8, vals, "->");
            const target = split_it.next().?;
            const replace_with = split_it.next().?;
            try buttons.append(allocator, .{
                .replace = .{
                    .target = target,
                    .replace_with = replace_with,
                },
            });
        } else {
            const x = try std.fmt.parseInt(u8, vals, 10);
            try buttons.append(allocator, .{ .append = x });
        }
    }

    var seen: std.AutoHashMap(u64, void) = .init(allocator);
    defer seen.deinit();

    return try dfs_part2(allocator, 0, buttons.items, 0, &seen);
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
