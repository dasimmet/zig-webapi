//! FormData Web API interface for constructing key/value form payloads
//! compatible with `fetch()` and HTML forms.
//! https://developer.mozilla.org/en-US/docs/Web/API/FormData

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const HTMLFormElement = @import("HTMLFormElement.zig");

// Shortcuts on imports
const FormData = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": FormData = .{ .handle = .null };

// init
/// Creates a new empty `FormData` object. Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/FormData
pub fn init() FormData {
    const h = zjb.global("FormData").new(.{});
    std.debug.assert(!h.isNull());
    std.debug.assert(@backingInt(h) != 0);
    return fromHandle(h);
}

/// Creates a `FormData` populated from `form` (`new FormData(form)`).
/// Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/FormData
pub fn fromForm(form: HTMLFormElement) FormData {
    std.debug.assert(!form.isNull());
    const h = zjb.global("FormData").new(.{form.handle});
    std.debug.assert(!h.isNull());
    return fromHandle(h);
}

// Public functions
/// Returns `true` if `FormData` is available in the current global scope.
pub fn isSupported() bool {
    const cls = zjb.ConstHandle.global.get("FormData", webapi.Handle);
    defer cls.release();
    return !cls.isNull();
}

/// Wraps a non-null JS `FormData` handle.
pub fn fromHandle(handle: webapi.Handle) FormData {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: FormData) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: FormData) void {
    self.handle.release();
}

/// Appends a UTF-8 string value for `name`.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/append
pub fn append(self: FormData, name: []const u8, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    const n = zjb.string(name);
    defer n.release();
    const v = zjb.string(value);
    defer v.release();
    self.handle.call("append", .{ n, v }, void);
}

/// Appends a `Blob` (or `File`) value for `name` with optional `filename`.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/append
pub fn appendBlob(
    self: FormData,
    name: []const u8,
    blob: webapi.Blob,
    filename: ?[]const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!blob.isNull());
    const n = zjb.string(name);
    defer n.release();
    if (filename) |fname| {
        const f = zjb.string(fname);
        defer f.release();
        self.handle.call("append", .{ n, blob.handle, f }, void);
    } else {
        self.handle.call("append", .{ n, blob.handle }, void);
    }
}

/// Sets (replacing any existing values for `name`) a UTF-8 string value.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/set
pub fn set(self: FormData, name: []const u8, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    const n = zjb.string(name);
    defer n.release();
    const v = zjb.string(value);
    defer v.release();
    self.handle.call("set", .{ n, v }, void);
}

/// Sets (replacing any existing values for `name`) a `Blob` with optional
/// `filename`.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/set
pub fn setBlob(
    self: FormData,
    name: []const u8,
    blob: webapi.Blob,
    filename: ?[]const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!blob.isNull());
    const n = zjb.string(name);
    defer n.release();
    if (filename) |fname| {
        const f = zjb.string(fname);
        defer f.release();
        self.handle.call("set", .{ n, blob.handle, f }, void);
    } else {
        self.handle.call("set", .{ n, blob.handle }, void);
    }
}

/// Returns the first value associated with `name`, or `.null` if absent.
/// Caller must `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/get
pub fn get(self: FormData, name: []const u8) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    const n = zjb.string(name);
    defer n.release();
    return self.handle.call("get", .{n}, webapi.Handle);
}

/// Copies the first string value associated with `name` into `buf`, or returns
/// `null` if absent.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/get
pub fn getText(self: FormData, name: []const u8, buf: []u8) ?[]u8 {
    std.debug.assert(buf.len > 0);
    const v = self.get(name);
    defer v.release();
    if (v.isNull()) return null;
    return webapi.String.readHandle(v, buf);
}

/// Returns a JS `Array` of all values associated with `name`.
/// Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/getAll
pub fn getAll(self: FormData, name: []const u8) webapi.Array {
    std.debug.assert(!self.handle.isNull());
    const n = zjb.string(name);
    defer n.release();
    return webapi.Array.fromHandle(
        self.handle.call("getAll", .{n}, webapi.Handle),
    );
}

/// Returns `true` if `FormData` contains at least one entry for `name`.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/has
pub fn has(self: FormData, name: []const u8) bool {
    std.debug.assert(!self.handle.isNull());
    const n = zjb.string(name);
    defer n.release();
    return self.handle.call("has", .{n}, bool);
}

/// Deletes all entries matching `name`.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/delete
pub fn delete(self: FormData, name: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    const n = zjb.string(name);
    defer n.release();
    self.handle.call("delete", .{n}, void);
}

/// Returns an iterator over keys (`formData.keys()`). Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/keys
pub fn keys(self: FormData) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("keys", .{}, webapi.Handle);
}

/// Returns an iterator over values (`formData.values()`). Caller must
/// `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/values
pub fn values(self: FormData) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("values", .{}, webapi.Handle);
}

/// Returns an iterator over `[name, value]` pairs (`formData.entries()`).
/// Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/entries
pub fn entries(self: FormData) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("entries", .{}, webapi.Handle);
}

/// Invokes `f(ctx, value_h)` for each entry. The value handle is released
/// automatically when `f` returns.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/forEach
pub fn forEach(
    self: FormData,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Handle) void,
) void {
    std.debug.assert(!self.handle.isNull());
    const cb = webapi.boundFunction(Context, ctx, f);
    defer cb.release();
    self.handle.call("forEach", .{cb}, void);
}

/// Like `forEach`, transferring ownership of the value handle to `f`, which
/// must call `.release()` when done.
/// https://developer.mozilla.org/en-US/docs/Web/API/FormData/forEach
pub fn forEachOwned(
    self: FormData,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Handle) void,
) void {
    std.debug.assert(!self.handle.isNull());
    const cb = webapi.boundFunctionOwned(Context, ctx, f);
    defer cb.release();
    self.handle.call("forEach", .{cb}, void);
}
