//! The bencode value tree.

const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const btree = @import("stdx").btree;

const Writer = @import("Writer.zig");

/// A dict: `[]const u8` keys in byte order, which is the order bencode
/// requires, so iteration is already the order the writer emits.
pub const Dict = btree.String(Value);

pub const Value = union(enum) {
    bytes: []const u8,
    int: i64,
    list: []const Value,
    dict: *Dict,

    /// Free every container this value owns. Byte strings that point into
    /// the input are not freed; the input is the caller's.
    pub fn deinit(self: *Value, allocator: Allocator) void {
        switch (self.*) {
            .int, .bytes => {},
            .list => |list| {
                for (@constCast(list)) |*item| item.deinit(allocator);
                allocator.free(list);
            },
            .dict => |dict| {
                var it = dict.iterator();
                while (it.next()) |entry| entry.value_ptr.deinit(allocator);
                dict.clearAndFree(allocator);
                allocator.destroy(dict);
            },
        }
        self.* = undefined;
    }

    pub fn format(v: Value, writer: *Io.Writer) Io.Writer.Error!void {
        var w: Writer = .init(writer);
        try w.write(v);
    }
};
