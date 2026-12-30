//! Type-safe wrapper for a browser `BroadcastChannel`.
//! https://developer.mozilla.org/en-US/docs/Web/API/BroadcastChannel

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const BroadcastChannel = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": BroadcastChannel = .{ .handle = .null };

// init
/// Opens or joins a `BroadcastChannel` identified by `name`.
/// Caller must `.release()` the returned wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/API/BroadcastChannel/BroadcastChannel
pub fn init(name: []const u8) BroadcastChannel {
    const name_s = zjb.string(name);
    defer name_s.release();
    return fromHandle(zjb.global("BroadcastChannel").new(.{name_s}));
}

// Public functions
/// Returns `true` if `BroadcastChannel` is available in the current global
/// scope.
pub fn isSupported() bool {
    const cls = zjb.ConstHandle.global.get("BroadcastChannel", webapi.Handle);
    defer cls.release();
    return !cls.isNull();
}

/// Wraps a non-null JS `BroadcastChannel` handle.
pub fn fromHandle(handle: webapi.Handle) BroadcastChannel {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: BroadcastChannel) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: BroadcastChannel) void {
    self.handle.release();
}

/// Broadcasts `message` bytes (`Uint8Array` view) to all other contexts
/// subscribed to the same channel name.
/// https://developer.mozilla.org/en-US/docs/Web/API/BroadcastChannel/postMessage
pub fn postMessage(self: BroadcastChannel, message: []const u8) void {
    const view = webapi.Uint8Array.viewOf(message);
    defer view.release();
    self.handle.call("postMessage", .{view.handle}, void);
}

/// Disconnects from the broadcast channel so it receives no further messages.
/// https://developer.mozilla.org/en-US/docs/Web/API/BroadcastChannel/close
pub fn close(self: BroadcastChannel) void {
    self.handle.call("close", .{}, void);
}

/// Attaches a context-bound listener receiving
/// `webapi.Event.EventFor(event)`.
pub fn addEventListener(
    self: BroadcastChannel,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(event.len > 0);
    webapi.boundEventListenerTyped(
        Context,
        webapi.Event.EventFor(event),
        event,
        self.handle,
        f,
        ctx,
    );
}

/// Attaches an owned-handle typed listener receiving
/// `webapi.Event.EventFor(event)`.
pub fn addEventListenerOwned(
    self: BroadcastChannel,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(event.len > 0);
    webapi.boundEventListenerTypedOwned(
        Context,
        webapi.Event.EventFor(event),
        event,
        self.handle,
        f,
        ctx,
    );
}
