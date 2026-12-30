//! Type-safe wrapper for the JavaScript `Map` collection.
//! https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const Map = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Map = .{ .handle = .null };

// init
/// Creates a new empty JavaScript `Map`. Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/Map
pub fn init() Map {
    const h = zjb.global("Map").new(.{});
    std.debug.assert(!h.isNull());
    std.debug.assert(@backingInt(h) != 0);
    return fromHandle(h);
}

/// Creates a JavaScript `Map` populated from an iterable of `[key, value]`
/// pairs. Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/Map
pub fn fromIterable(iterable: webapi.Handle) Map {
    std.debug.assert(!iterable.isNull());
    const h = zjb.global("Map").new(.{iterable});
    std.debug.assert(!h.isNull());
    return fromHandle(h);
}

// Public functions
/// Returns `true` if `Map` is available in the current global scope.
pub fn isSupported() bool {
    const cls = zjb.ConstHandle.global.get("Map", webapi.Handle);
    defer cls.release();
    return !cls.isNull();
}

/// Wraps a non-null JavaScript `Map` handle.
pub fn fromHandle(handle: webapi.Handle) Map {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Map) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Map) void {
    self.handle.release();
}

/// Returns the number of key/value entries (`map.size`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/size
pub fn size(self: Map) usize {
    std.debug.assert(!self.handle.isNull());
    const raw = self.handle.get("size", f64);
    if (raw > 0.0 and raw < 9.0e15) {
        return @intFromFloat(raw);
    }
    return 0;
}

/// Sets `key` to `value` (`map.set(key, value)`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/set
pub fn set(self: Map, key: anytype, value: anytype) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("set", .{ key, value }, void);
}

/// Sets UTF-8 string `key` to `value`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/set
pub fn setString(self: Map, key: []const u8, value: anytype) void {
    std.debug.assert(!self.handle.isNull());
    const k = zjb.string(key);
    defer k.release();
    self.handle.call("set", .{ k, value }, void);
}

/// Returns the value associated with `key` as `RetType` (`map.get(key)`).
/// Caller must `.release()` when `RetType` is `webapi.Handle`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/get
pub fn get(self: Map, key: anytype, comptime RetType: type) RetType {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("get", .{key}, RetType);
}

/// Returns the value associated with UTF-8 string `key` as `RetType`.
/// Caller must `.release()` when `RetType` is `webapi.Handle`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/get
pub fn getString(
    self: Map,
    key: []const u8,
    comptime RetType: type,
) RetType {
    std.debug.assert(!self.handle.isNull());
    const k = zjb.string(key);
    defer k.release();
    return self.handle.call("get", .{k}, RetType);
}

/// Returns `true` if `key` exists in the map (`map.has(key)`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/has
pub fn has(self: Map, key: anytype) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("has", .{key}, bool);
}

/// Returns `true` if UTF-8 string `key` exists in the map.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/has
pub fn hasString(self: Map, key: []const u8) bool {
    std.debug.assert(!self.handle.isNull());
    const k = zjb.string(key);
    defer k.release();
    return self.handle.call("has", .{k}, bool);
}

/// Removes `key` from the map, returning `true` if it was present.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/delete
pub fn delete(self: Map, key: anytype) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("delete", .{key}, bool);
}

/// Removes UTF-8 string `key` from the map, returning `true` if present.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/delete
pub fn deleteString(self: Map, key: []const u8) bool {
    std.debug.assert(!self.handle.isNull());
    const k = zjb.string(key);
    defer k.release();
    return self.handle.call("delete", .{k}, bool);
}

/// Removes all entries from the map (`map.clear()`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/clear
pub fn clear(self: Map) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("clear", .{}, void);
}

/// Returns an iterator over map keys (`map.keys()`). Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/keys
pub fn keys(self: Map) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("keys", .{}, webapi.Handle);
}

/// Returns an iterator over map values (`map.values()`). Caller must
/// `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/values
pub fn values(self: Map) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("values", .{}, webapi.Handle);
}

/// Returns an iterator over `[key, value]` pairs (`map.entries()`). Caller
/// must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/entries
pub fn entries(self: Map) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("entries", .{}, webapi.Handle);
}

/// Invokes `f(ctx, value_h)` for each entry in insertion order. The value
/// handle is borrowed and released automatically when `f` returns.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/forEach
pub fn forEach(
    self: Map,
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
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Map/forEach
pub fn forEachOwned(
    self: Map,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Handle) void,
) void {
    std.debug.assert(!self.handle.isNull());
    const cb = webapi.boundFunctionOwned(Context, ctx, f);
    defer cb.release();
    self.handle.call("forEach", .{cb}, void);
}
