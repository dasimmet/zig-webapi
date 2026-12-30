//! Type-safe wrapper for JavaScript `Array` instances.
//! https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Array

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const Array = @This();
const String = webapi.String;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Array = .{ .handle = .null };

// init
/// Creates a new empty JavaScript array (`new Array()`).
/// Caller must `.release()` the returned wrapper.
pub fn init() Array {
    const h = zjb.global("Array").new(.{});
    std.debug.assert(!h.isNull());
    return fromHandle(h);
}

// Public functions

/// Creates a new JavaScript array populated with UTF-8 strings from `items`.
/// Caller must `.release()` the returned wrapper.
pub fn fromStrings(items: []const []const u8) Array {
    const arr = init();
    for (items) |it| {
        arr.pushString(it);
    }
    return arr;
}

/// Returns `true` if `handle` is a JavaScript `Array` (`Array.isArray`).
pub fn isArray(handle: webapi.Handle) bool {
    if (handle.isNull()) return false;
    return zjb.global("Array").call("isArray", .{handle}, bool);
}

/// Wraps a non-null JavaScript array handle.
pub fn fromHandle(handle: webapi.Handle) Array {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Array) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Array) void {
    self.handle.release();
}

/// Returns the array length (`arr.length`).
pub fn len(self: Array) usize {
    std.debug.assert(!self.handle.isNull());
    return @intCast(@max(0, self.handle.get("length", i32)));
}

/// Appends `value` to the end of the array (`arr.push(value)`).
pub fn push(self: Array, value: anytype) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("push", .{value}, void);
}

/// Appends a UTF-8 JavaScript string copy of `value` to the array.
pub fn pushString(self: Array, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(value);
    defer s.release();
    self.handle.call("push", .{s}, void);
}

/// Reads the element at `index` as `RetType`.
pub fn get(
    self: Array,
    index: usize,
    comptime RetType: type,
) RetType {
    std.debug.assert(!self.handle.isNull());
    return self.handle.indexGet(@as(f64, @floatFromInt(index)), RetType);
}

/// Copies all non-null elements as UTF-8 strings into an allocated slice.
pub fn toStringsAlloc(
    self: Array,
    allocator: std.mem.Allocator,
) ![][]u8 {
    std.debug.assert(!self.handle.isNull());
    const count = self.len();
    var out: std.ArrayList([]u8) = .empty;
    errdefer {
        for (out.items) |s| allocator.free(s);
        out.deinit(allocator);
    }
    try out.ensureTotalCapacity(allocator, count);
    for (0..count) |i| {
        const item = self.get(i, webapi.Handle);
        if (item.isNull()) {
            item.release();
            continue;
        }
        defer item.release();
        try out.append(allocator, try String.readHandleAlloc(allocator, item));
    }
    return out.toOwnedSlice(allocator);
}
