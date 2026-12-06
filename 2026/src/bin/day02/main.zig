const std = @import("std");
const Io = std.Io;
const comp_config = @import("comp_config");

/// Embedded at compile time. Pick the file with `zig build dayNN -Dinput=<name>.txt`
/// (default `input.txt`); it is looked up next to this file.
const input = @embedFile(comp_config.input_file);

const State = struct {
    const waypoints = "roygbv";

    i: usize = 0,

    fn current(self: @This()) u8 {
        return waypoints[self.i];
    }

    fn advance(self: *@This()) void {
        if (self.i == waypoints.len - 1) {
            self.i = 0;
        } else {
            self.i += 1;
        }
    }

    pub fn next(self: *@This(), waypoint: u8) u64 {
        self.advance();
        var count: u64 = 1;

        while (waypoints[self.i] != waypoint) {
            self.advance();
            count += 1;
        }

        return count;
    }
};

fn get_priority(current: u8) [6]u8 {
    const waypoints = "roygbv";
    var pos = std.mem.find(u8, waypoints, &[_]u8{current}).?;

    var res: [6]u8 = undefined;
    for (0..6) |j| {
        res[j] = waypoints[pos];
        if (pos == 0) {
            pos = 5;
        } else {
            pos -= 1;
        }
    }

    return res;
}

fn part1(allocator: std.mem.Allocator, buf: []const u8) !u64 {
    _ = allocator;
    const stripped_buf = std.mem.cutSuffix(u8, buf, "\n").?;

    var res: u64 = 0;
    var state: State = .{};
    for (stripped_buf) |c| {
        res += state.next(c);
    }

    return res;
}


fn part2(allocator: std.mem.Allocator, buf: []const u8) !u64 {
    var map = std.AutoHashMap(u8, usize).init(allocator);
    defer map.deinit();

    const stripped_buf = std.mem.cutSuffix(u8, buf, "\n").?;

    for (stripped_buf) |c| {
        if (!map.contains(c)) try map.put(c, 0);
        try map.put(c, map.get(c).? + 1);
    }

    var state: State = .{};
    var res: u64 = 0;
    for (0..stripped_buf.len) |_| {
        const priority = get_priority(state.current());
        for (priority) |waypoint| {
            const val = map.get(waypoint);
            if (val != null and val.? > 0) {
                try map.put(waypoint, val.? - 1);
                res += state.next(waypoint);
                break;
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
