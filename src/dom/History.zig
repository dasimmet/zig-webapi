//! History Web API interface allowing manipulation of session history.
//! https://developer.mozilla.org/en-US/docs/Web/API/History

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");

// Shortcuts on imports
const History = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": History = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `History` handle.
pub fn fromHandle(handle: webapi.Handle) History {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: History) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: History) void {
    self.handle.release();
}

/// Adds an entry to the browser's session history stack.
/// https://developer.mozilla.org/en-US/docs/Web/API/History/pushState
pub fn pushState(
    self: History,
    data: webapi.Handle,
    title: []const u8,
    url: []const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const title_s = zjb.string(title);
    defer title_s.release();
    const url_s = zjb.string(url);
    defer url_s.release();
    self.handle.call("pushState", .{ data, title_s, url_s }, void);
}

/// Modifies the current history entry without reloading the document.
/// https://developer.mozilla.org/en-US/docs/Web/API/History/replaceState
pub fn replaceState(
    self: History,
    data: webapi.Handle,
    title: []const u8,
    url: []const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const title_s = zjb.string(title);
    defer title_s.release();
    const url_s = zjb.string(url);
    defer url_s.release();
    self.handle.call("replaceState", .{ data, title_s, url_s }, void);
}
