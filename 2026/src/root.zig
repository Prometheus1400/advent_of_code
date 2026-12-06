//! Shared helpers for all days, importable from a day as `@import("aoc")`.
//! Puzzle input is embedded per day (see `comp_config.input_file` in build.zig), so
//! there is no input-reading code here.

const std = @import("std");

test {
    std.testing.refAllDecls(@This());
}
