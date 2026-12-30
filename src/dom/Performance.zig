//! Performance Web API interface providing timing and profiling info.
//! https://developer.mozilla.org/en-US/docs/Web/API/Performance

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");

// Shortcuts on imports
const Performance = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Performance = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `Performance` handle.
pub fn fromHandle(handle: webapi.Handle) Performance {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: Performance) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Performance) void {
    self.handle.release();
}

/// Returns a high-resolution monotonic timestamp in milliseconds.
/// https://developer.mozilla.org/en-US/docs/Web/API/Performance/now
pub fn now(self: Performance) f64 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.call("now", .{}, f64);
}
