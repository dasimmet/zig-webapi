//! Type-safe wrapper for plain JavaScript `Object` instances.
//! https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Object

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const Object = @This();
const String = webapi.String;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Object = .{ .handle = .null };

// init
/// Creates a new empty JavaScript object (`new Object()`).
/// Caller must `.release()` the returned wrapper.
pub fn init() Object {
    const h = zjb.global("Object").new(.{});
    std.debug.assert(!h.isNull());
    return fromHandle(h);
}

// Public functions

/// Wraps a non-null JavaScript object handle.
pub fn fromHandle(handle: webapi.Handle) Object {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Object) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Object) void {
    self.handle.release();
}

/// Reads JS property `field` as `RetType`.
pub fn get(
    self: Object,
    comptime field: []const u8,
    comptime RetType: type,
) RetType {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    return self.handle.get(field, RetType);
}

/// Sets JS property `field` to `value`.
pub fn set(self: Object, comptime field: []const u8, value: anytype) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    self.handle.set(field, value);
}

/// Sets JS property `field` to a UTF-8 JavaScript string copy of `value`.
pub fn setString(
    self: Object,
    comptime field: []const u8,
    value: []const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    const s = zjb.string(value);
    defer s.release();
    self.handle.set(field, s);
}

/// Sets JS property `field` to a compile-time constant string `value`.
pub fn setConstString(
    self: Object,
    comptime field: []const u8,
    comptime value: []const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    self.handle.set(field, zjb.constString(value));
}

/// Reads JS string property `field` into an allocated UTF-8 slice, or `null`
/// if missing/null/undefined.
pub fn getStringAlloc(
    self: Object,
    allocator: std.mem.Allocator,
    comptime field: []const u8,
) !?[]u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    const h = self.handle.get(field, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return null;
    }
    defer h.release();
    return try String.readHandleAlloc(allocator, h);
}

/// Returns `true` if `field` is an own property of this object
/// (`Object.hasOwn(obj, field)`).
pub fn hasOwn(self: Object, comptime field: []const u8) bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    return zjb.global("Object").call(
        "hasOwn",
        .{ self.handle, zjb.constString(field) },
        bool,
    );
}
