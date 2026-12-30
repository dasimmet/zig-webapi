//! LaunchQueue Web API interface for handling PWA launch parameters.
//! Exposed on `window.launchQueue` in browsers supporting Launch Handler API.
//! https://developer.mozilla.org/en-US/docs/Web/API/LaunchQueue

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const LaunchParams = @import("LaunchParams.zig");

// Shortcuts on imports
const LaunchQueue = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": LaunchQueue = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS LaunchQueue handle.
pub fn fromHandle(handle: webapi.Handle) LaunchQueue {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: LaunchQueue) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: LaunchQueue) void {
    self.handle.release();
}

/// Registers a context-bound consumer callback invoked with a borrowed
/// `LaunchParams` whenever the PWA is launched with queued launch parameters.
/// https://developer.mozilla.org/en-US/docs/Web/API/LaunchQueue/setConsumer
pub fn setConsumer(
    self: LaunchQueue,
    comptime Context: type,
    ctx: *Context,
    comptime consumer: *const fn (*Context, LaunchParams) void,
) void {
    self.setConsumerImpl(Context, false, ctx, consumer);
}

/// Like `setConsumer`, but transfers ownership of `LaunchParams` to `consumer`,
/// which must call `.release()` when done.
/// https://developer.mozilla.org/en-US/docs/Web/API/LaunchQueue/setConsumer
pub fn setConsumerOwned(
    self: LaunchQueue,
    comptime Context: type,
    ctx: *Context,
    comptime consumer: *const fn (*Context, LaunchParams) void,
) void {
    self.setConsumerImpl(Context, true, ctx, consumer);
}

// Extra classes and constants
/// Alias for `LaunchParams`.
pub const Params = LaunchParams;

// Private declarations
fn setConsumerImpl(
    self: LaunchQueue,
    comptime Context: type,
    comptime owned: bool,
    ctx: *Context,
    comptime consumer: *const fn (*Context, LaunchParams) void,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    std.debug.assert(@intFromPtr(ctx) != 0 or @sizeOf(Context) == 0);

    const Wrapper = struct {
        fn call(inner_ctx: *Context, params_h: webapi.Handle) void {
            consumer(inner_ctx, LaunchParams.fromHandle(params_h));
        }
    };
    const cb = if (owned)
        webapi.boundFunctionOwned(Context, ctx, &Wrapper.call)
    else
        webapi.boundFunction(Context, ctx, &Wrapper.call);
    defer cb.release();
    self.handle.call("setConsumer", .{cb}, void);
}
