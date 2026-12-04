//! GPUUncapturedErrorEvent Web API interface emitted on `GPUDevice` when an
//! uncaptured WebGPU validation, out-of-memory, or internal error occurs.
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUUncapturedErrorEvent

// 1. Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const Event = @import("../Event.zig");

// 2. Shortcuts on imports
const GPUUncapturedErrorEvent = @This();
const WebGPU = webapi.WebGPU;
const zjb = webapi.zjb;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": GPUUncapturedErrorEvent = .{ .handle = .null };

// 7. Public functions
/// Wraps a non-null JS `GPUUncapturedErrorEvent` handle.
pub fn fromHandle(handle: zjb.Handle) GPUUncapturedErrorEvent {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Views a base `Event` handle as a `GPUUncapturedErrorEvent`.
pub fn fromEvent(ev: Event) GPUUncapturedErrorEvent {
    std.debug.assert(!ev.isNull());
    std.debug.assert(@backingInt(ev.handle) != 0);
    return fromHandle(ev.handle);
}

/// Returns a base `Event` view over this `GPUUncapturedErrorEvent`.
pub fn asEvent(self: GPUUncapturedErrorEvent) Event {
    return Event.fromHandle(self.handle);
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: GPUUncapturedErrorEvent) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle when owned.
pub fn release(self: GPUUncapturedErrorEvent) void {
    self.handle.release();
}

/// Returns the `WebGPU.Error` associated with this event (`event.error`).
/// Caller must `.release()` the returned `WebGPU.Error` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUUncapturedErrorEvent/error
pub fn gpuError(self: GPUUncapturedErrorEvent) WebGPU.Error {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const err_h = self.handle.get("error", zjb.Handle);
    if (err_h.isNull()) {
        err_h.release();
        return .null;
    }
    return WebGPU.Error.fromHandle(err_h);
}
