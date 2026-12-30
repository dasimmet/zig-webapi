//! Type-safe wrapper for the JavaScript `Set` collection.
//! https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const Set = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Set = .{ .handle = .null };

// init
/// Creates a new empty JavaScript `Set`. Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/Set
pub fn init() Set {
    const h = zjb.global("Set").new(.{});
    std.debug.assert(!h.isNull());
    std.debug.assert(@backingInt(h) != 0);
    return fromHandle(h);
}

/// Creates a JavaScript `Set` populated from `iterable`. Caller must
/// `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/Set
pub fn fromIterable(iterable: webapi.Handle) Set {
    std.debug.assert(!iterable.isNull());
    const h = zjb.global("Set").new(.{iterable});
    std.debug.assert(!h.isNull());
    return fromHandle(h);
}

// Public functions
/// Returns `true` if `Set` is available in the current global scope.
pub fn isSupported() bool {
    const cls = zjb.ConstHandle.global.get("Set", webapi.Handle);
    defer cls.release();
    return !cls.isNull();
}

/// Wraps a non-null JavaScript `Set` handle.
pub fn fromHandle(handle: webapi.Handle) Set {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Set) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Set) void {
    self.handle.release();
}

/// Returns the number of elements (`set.size`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/size
pub fn size(self: Set) usize {
    std.debug.assert(!self.handle.isNull());
    const raw = self.handle.get("size", f64);
    if (raw > 0.0 and raw < 9.0e15) {
        return @intFromFloat(raw);
    }
    return 0;
}

/// Inserts `value` into the set (`set.add(value)`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/add
pub fn add(self: Set, value: anytype) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("add", .{value}, void);
}

/// Inserts UTF-8 string `value` into the set.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/add
pub fn addString(self: Set, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(value);
    defer s.release();
    self.handle.call("add", .{s}, void);
}

/// Returns `true` if `value` is present in the set (`set.has(value)`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/has
pub fn has(self: Set, value: anytype) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("has", .{value}, bool);
}

/// Returns `true` if UTF-8 string `value` is present in the set.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/has
pub fn hasString(self: Set, value: []const u8) bool {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(value);
    defer s.release();
    return self.handle.call("has", .{s}, bool);
}

/// Removes `value` from the set, returning `true` if it was present.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/delete
pub fn delete(self: Set, value: anytype) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("delete", .{value}, bool);
}

/// Removes UTF-8 string `value` from the set, returning `true` if present.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/delete
pub fn deleteString(self: Set, value: []const u8) bool {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(value);
    defer s.release();
    return self.handle.call("delete", .{s}, bool);
}

/// Removes all elements from the set (`set.clear()`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/clear
pub fn clear(self: Set) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("clear", .{}, void);
}

/// Returns an iterator over set values (`set.values()`). Caller must
/// `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/values
pub fn values(self: Set) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("values", .{}, webapi.Handle);
}

/// Returns an iterator over `[value, value]` entries (`set.entries()`).
/// Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/entries
pub fn entries(self: Set) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("entries", .{}, webapi.Handle);
}

/// Invokes `f(ctx, value_h)` for each element in insertion order. The value
/// handle is borrowed and released automatically when `f` returns.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/forEach
pub fn forEach(
    self: Set,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Handle) void,
) void {
    std.debug.assert(!self.handle.isNull());
    const cb = webapi.boundFunction(Context, ctx, f);
    defer cb.release();
    self.handle.call("forEach", .{cb}, void);
}

/// Like `forEach`, but transfers ownership of the value handle to `f`, which
/// must call `.release()` when done.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Set/forEach
pub fn forEachOwned(
    self: Set,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Handle) void,
) void {
    std.debug.assert(!self.handle.isNull());
    const cb = webapi.boundFunctionOwned(Context, ctx, f);
    defer cb.release();
    self.handle.call("forEach", .{cb}, void);
}
