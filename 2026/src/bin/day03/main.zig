const std = @import("std");
const Io = std.Io;
const comp_config = @import("comp_config");

/// Embedded at compile time. Pick the file with `zig build dayNN -Dinput=<name>.txt`
/// (default `input.txt`); it is looked up next to this file.
const input = @embedFile(comp_config.input_file);

const print = std.debug.print;

const Coordinate = struct { usize, usize };
const SquareSet = std.AutoHashMap(struct { top_left: Coordinate, bottom_right: Coordinate }, void);

fn buildGrid(allocator: std.mem.Allocator, buf: []const u8) ![][]const u8 {
    var grid_builder: std.ArrayList([]const u8) = .empty;
    errdefer grid_builder.deinit(allocator);

    var it = std.mem.splitAny(u8, std.mem.trim(u8, buf, "\n"), "\n");
    while (it.next()) |line| {
        try grid_builder.append(allocator, line);
    }

    const grid = try grid_builder.toOwnedSlice(allocator);
    errdefer allocator.free(grid);

    return grid;
}

fn part1(allocator: std.mem.Allocator, buf: []const u8) !u64 {
    const grid = try buildGrid(allocator, buf);
    defer allocator.free(grid);

    var res: u64 = 0;
    for (0..grid.len) |r| {
        for (0..grid[r].len) |c| {
            // skip checking square
            if (grid[r][c] != '#') continue;

            // check for ALL possible squares with this as the top left coordinate
            // search right
            for (c + 1..grid[r].len) |top_right| {
                if (grid[r][top_right] != '#') continue;

                const len = top_right - c;

                if (r + len < grid.len and grid[r + len][c] == '#' and grid[r + len][c + len] == '#') {
                    res += 1;
                }
            }
        }
    }

    return res;
}

fn part2(allocator: std.mem.Allocator, buf: []const u8) !u64 {
    const grid = try buildGrid(allocator, buf);
    defer allocator.free(grid);

    var res: u64 = 0;
    for (0..grid.len) |r| {
        for (0..grid[r].len) |c| {
            // skip checking square
            if (grid[r][c] != '#') continue;

            // check for ALL possible squares with this either:
            // 1. as the top left coordinate (non rotated)
            // 2. as the left-most coordinate (rotated)

            // search right
            for (c + 1..grid[r].len) |top_right| {
                if (grid[r][top_right] != '#') continue;

                // for case 1 we do the same thing as part 1
                const len = top_right - c;
                if (r + len < grid.len and grid[r + len][c] == '#' and grid[r + len][c + len] == '#') {
                    res += 1;
                }
            }

            // .#... <- find this one as top-right
            // ....#
            // .....
            // #.... <- check this one
            // ...#.
            // r = 3, c = 0
            // r_p = 0, c_p = 1
            // y = 3
            // x = 1
            // r + x = 4
            // x + y = 3
            // 4, 3 is a #
            // r_p + x = 1
            // c_p + y = 4

            // for case 2 we look for all other '#' that are NOT on the same row, and are farther right and above
            // any rotated square must have a left-most point - that is what we are exploiting
            for (0..r) |r_p| {
                for (c + 1..grid[r].len) |c_p| {
                    if (grid[r_p][c_p] != '#') continue;

                    // use slope to check other 2 possible coordinates
                    const y = r - r_p;
                    const x = c_p - c;

                    if ((r + x < grid.len and c + y < grid[r].len and grid[r + x][c + y] == '#') and
                        (r_p + x < grid.len and c_p + y < grid[r].len and grid[r_p + x][c_p + y] == '#'))
                    {
                        res += 1;
                    }
                }
            }
        }
    }

    return res;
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
