//! LockManager Web API interface (Web Locks API) for coordinating async
//! exclusive or shared locks across tabs and workers.
//! https://developer.mozilla.org/en-US/docs/Web/API/LockManager

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");

// Shortcuts on imports
const LockManager = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": LockManager = .{ .handle = .null };

// Types
/// Access mode for a requested Web Lock.
/// https://developer.mozilla.org/en-US/docs/Web/API/LockManager/request#mode
pub const Mode = enum {
    exclusive,
    shared,
};

/// Options passed to `LockManager.requestWithOptions`.
/// https://developer.mozilla.org/en-US/docs/Web/API/LockManager/request#options
pub const Options = struct {
    mode: Mode = .exclusive,
    if_available: bool = false,
    steal: bool = false,
    signal: ?webapi.Handle = null,

    /// Serializes options to a JS dictionary handle. Caller must `.release()`.
    pub fn toHandle(self: Options) webapi.Handle {
        const obj = webapi.Object.init();
        obj.set("mode", webapi.constTagName(self.mode));
        if (self.if_available) obj.set("ifAvailable", true);
        if (self.steal) obj.set("steal", true);
        if (self.signal) |sig| obj.set("signal", sig);
        return obj.handle;
    }
};

// Public functions
/// Wraps a non-null JS `LockManager` handle.
pub fn fromHandle(handle: webapi.Handle) LockManager {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: LockManager) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: LockManager) void {
    self.handle.release();
}

/// Requests an exclusive lock named `name`, invoking `f(ctx, lock_h)` with a
/// borrowed `Lock` handle (released automatically when `f` returns).
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/LockManager/request
pub fn request(
    self: LockManager,
    name: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Handle) void,
) webapi.Promise {
    return self.requestInternal(name, null, Context, false, ctx, f);
}

/// Like `request`, transferring ownership of the `Lock` handle to `f`, which
/// must call `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/LockManager/request
pub fn requestOwned(
    self: LockManager,
    name: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Handle) void,
) webapi.Promise {
    return self.requestInternal(name, null, Context, true, ctx, f);
}

/// Requests a lock named `name` with `options`, passing a borrowed `Lock`
/// handle (or `.null` when `if_available` is true and unavailable) to `f`.
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/LockManager/request
pub fn requestWithOptions(
    self: LockManager,
    name: []const u8,
    options: Options,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Handle) void,
) webapi.Promise {
    return self.requestInternal(name, options, Context, false, ctx, f);
}

/// Like `requestWithOptions`, transferring ownership of the `Lock` handle to
/// `f`, which must call `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/LockManager/request
pub fn requestWithOptionsOwned(
    self: LockManager,
    name: []const u8,
    options: Options,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Handle) void,
) webapi.Promise {
    return self.requestInternal(name, options, Context, true, ctx, f);
}

/// Queries the currently held and pending locks for this origin.
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/LockManager/query
pub fn query(self: LockManager) webapi.Promise {
    std.debug.assert(!self.handle.isNull());
    const p = self.handle.call("query", .{}, webapi.Handle);
    std.debug.assert(!p.isNull());
    return .fromHandle(p);
}

// Private declarations
fn requestInternal(
    self: LockManager,
    name: []const u8,
    options: ?Options,
    comptime Context: type,
    comptime owned: bool,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Handle) void,
) webapi.Promise {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(name.len > 0);
    const n = zjb.string(name);
    defer n.release();
    const cb = if (owned)
        webapi.boundFunctionOwned(Context, ctx, f)
    else
        webapi.boundFunction(Context, ctx, f);
    defer cb.release();

    const p = if (options) |opt| blk: {
        const opt_h = opt.toHandle();
        defer opt_h.release();
        break :blk self.handle.call("request", .{ n, opt_h, cb }, webapi.Handle);
    } else self.handle.call("request", .{ n, cb }, webapi.Handle);
    std.debug.assert(!p.isNull());
    return .fromHandle(p);
}
