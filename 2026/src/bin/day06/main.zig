const std = @import("std");
const Io = std.Io;
const comp_config = @import("comp_config");

/// Embedded at compile time. Pick the file with `zig build dayNN -Dinput=<name>.txt`
/// (default `input.txt`); it is looked up next to this file.
const input = @embedFile(comp_config.input_file);
const print = std.debug.print;

fn createGrid(allocator: std.mem.Allocator, buf: []const u8) ![][]u64 {
    var adj: std.AutoHashMap(u64, std.AutoHashMap(u64, void)) = .init(allocator);

    var line_it = std.mem.splitSequence(u8, std.mem.trimEnd(u8, buf, "\n"), "\n");
    while (line_it.next()) |line| {
        var it = std.mem.splitSequence(u8, line, "-");
        const key = try std.fmt.parseInt(u64, it.next().?, 10);
        var values_it = std.mem.splitSequence(u8, it.next().?, ",");
        while (values_it.next()) |value_str| {
            const value = try std.fmt.parseInt(u64, value_str, 10);
            if (!adj.contains(key)) {
                try adj.put(key, .init(allocator));
            }
            if (!adj.contains(value)) {
                try adj.put(value, .init(allocator));
            }
            try adj.getPtr(key).?.put(value, undefined);
            try adj.getPtr(value).?.put(key, undefined);
        }
    }

    // let's get one edge of the grid (shortest path from one corner to another)
    // corners have count 2 in their adjacency list
    //
    // we can find an edge just by making sure the next element has 3 connections always
    // until we get to 2 again

    var start_corner: u64 = undefined;
    var it = adj.iterator();
    while (it.next()) |entry| {
        if (entry.value_ptr.count() == 2) {
            start_corner = entry.key_ptr.*;
            break;
        }
    }

    var edge: std.ArrayList(u64) = .empty;
    try edge.append(allocator, start_corner);
    outer: while (true) {
        const vals = adj.get(edge.last().?).?;
        var vals_it = vals.iterator();
        while (vals_it.next()) |vals_entry| {
            const val = vals_entry.key_ptr.*;
            if (std.mem.containsAtLeast(u64, edge.items, 1, &.{val})) {
                continue;
            }
            if (adj.get(val).?.count() == 3) {
                try edge.append(allocator, val);
                break;
            }
            if (adj.get(val).?.count() == 2) {
                try edge.append(allocator, val);
                break :outer;
            }
        }
    }

    var seen: std.AutoHashMap(u64, void) = .init(allocator);
    for (edge.items) |c| {
        try seen.put(c, undefined);
    }

    var grid: std.ArrayList([]u64) = .empty;
    try grid.append(allocator, try edge.toOwnedSlice(allocator));

    while (true) {
        const prev_line = grid.last().?;
        var new_line: std.ArrayList(u64) = .empty;

        for (prev_line) |c| {
            var adj_it = adj.get(c).?.iterator();
            while (adj_it.next()) |c_adj| {
                if (seen.contains(c_adj.key_ptr.*)) {
                    continue;
                }
                try new_line.append(allocator, c_adj.key_ptr.*);
                try seen.put(c_adj.key_ptr.*, undefined);
            }
        }

        if (new_line.items.len == 0) {
            break;
        }

        try grid.append(allocator, try new_line.toOwnedSlice(allocator));
    }

    return try grid.toOwnedSlice(allocator);
}

fn part1(allocator: std.mem.Allocator, buf: []const u8) !u64 {
    const grid = try createGrid(allocator, buf);

    const middle_row = grid[grid.len / 2];
    return middle_row[middle_row.len / 2];
}

const Coordinates = struct { r: i64, c: i64 };
const Offset = struct { x: i64, y: i64 };

fn find(grid: [][]u64, num: u64) !Coordinates {
    for (grid, 0..) |row, r| {
        for (row, 0..) |col, c| {
            if (col == num) {
                return .{
                    .r = @intCast(r),
                    .c = @intCast(c),
                };
            }
        }
    }

    return error.NotFound;
}

fn normalize(target: Coordinates, ref: Coordinates) Offset {
    return .{
        .x = ref.c - target.c,
        .y = ref.r - target.r,
    };
}

fn denormalize(target: Coordinates, offset: Offset) Coordinates {
    return .{
        .c = target.c + offset.x,
        .r = target.r + offset.y,
    };
}

fn getOffset(grid: [][]u64) !Offset {
    const ref1: Coordinates = .{ .r = 47, .c = 30 };
    const coord1 = try find(grid, 1);
    return normalize(coord1, ref1);
}

fn check(grid: [][]u64) !bool {
    const ref1: Coordinates = .{ .r = 47, .c = 30 };
    const ref2: Coordinates = .{ .r = 29, .c = 59 };
    const ref3: Coordinates = .{ .r = 56, .c = 35 };

    const coord1 = try find(grid, 1);
    const coord2 = try find(grid, 2);
    const coord3 = try find(grid, 3);

    const offset = normalize(coord1, ref1);

    const denormalized2 = denormalize(coord2, offset);
    const denormalized3 = denormalize(coord3, offset);

    if (!std.meta.eql(denormalized2, ref2) or !std.meta.eql(denormalized3, ref3)) {
        return false;
    }
    return true;
}

// 1, 2, 3
// 4, 5, 6
// 7, 8, 9
// rotated clockwise:
// 7, 4, 1
// 8, 5, 2
// 9, 6, 3
fn rotate(allocator: std.mem.Allocator, grid: [][]u64) ![][]u64 {
    const new_grid = try allocator.alloc([]u64, grid.len);
    errdefer {
        for (new_grid) |row| {
            allocator.free(row);
        }
        allocator.free(new_grid);
    }

    for (new_grid) |*row| {
        row.* = try allocator.alloc(u64, grid[0].len);
        @memset(row.*, 0);
    }

    for (new_grid, 0..) |row, i| {
        for (row, 0..) |*col, j| {
            col.* = grid[grid.len - 1 - j][i];
        }
    }

    return new_grid;
}

fn flip(allocator: std.mem.Allocator, grid: [][]u64) ![][]u64 {
    const new_grid = try allocator.alloc([]u64, grid.len);
    errdefer {
        for (new_grid) |row| {
            allocator.free(row);
        }
        allocator.free(new_grid);
    }

    for (new_grid) |*row| {
        row.* = try allocator.alloc(u64, grid[0].len);
        @memset(row.*, 0);
    }

    for (new_grid, 0..) |row, i| {
        for (row, 0..) |*col, j| {
            col.* = grid[i][row.len - 1 - j];
        }
    }

    return new_grid;
}

fn part2(allocator: std.mem.Allocator, buf: []const u8) ![]const u8 {
    const grid = try createGrid(allocator, buf);

    var cur_grid = grid;
    for (0..4) |_| {
        if (try check(cur_grid)) {
            const coords = denormalize(try find(cur_grid, 2026), try getOffset(cur_grid));
            return allocator.print("{d},{d}", .{ coords.r, coords.c });
        }
        const flipped = try flip(allocator, cur_grid);
        if (try check(flipped)) {
            const coords = denormalize(try find(flipped, 2026), try getOffset(flipped));
            return allocator.print("{d},{d}", .{ coords.r, coords.c });
        }

        cur_grid = try rotate(allocator, cur_grid);
    }

    return error.NotFound;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena = init.arena;

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const out = &stdout_file_writer.interface;

    try out.print("Part 1: {d}\n", .{try part1(arena.allocator(), input)});
    try out.print("Part 2: {s}\n", .{try part2(arena.allocator(), input)});
    try out.flush();
}
