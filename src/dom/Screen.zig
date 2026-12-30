//! Screen Web API interface representing display geometry and color depth.
//! https://developer.mozilla.org/en-US/docs/Web/API/Screen

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");

// Shortcuts on imports
const Screen = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: zjb.Handle,
pub const @"null": Screen = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `Screen` handle.
pub fn fromHandle(handle: zjb.Handle) Screen {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Screen) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Screen) void {
    self.handle.release();
}

/// Returns the total screen width in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/Screen/width
pub fn width(self: Screen) i32 {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("width", i32);
}

/// Returns the total screen height in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/Screen/height
pub fn height(self: Screen) i32 {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("height", i32);
}

/// Returns the available screen width (excluding OS UI) in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/Screen/availWidth
pub fn availWidth(self: Screen) i32 {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("availWidth", i32);
}

/// Returns the available screen height (excluding OS UI) in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/Screen/availHeight
pub fn availHeight(self: Screen) i32 {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("availHeight", i32);
}

/// Returns the display color depth in bits per pixel.
/// https://developer.mozilla.org/en-US/docs/Web/API/Screen/colorDepth
pub fn colorDepth(self: Screen) i32 {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("colorDepth", i32);
}

/// Returns the display bit depth in bits per pixel.
/// https://developer.mozilla.org/en-US/docs/Web/API/Screen/pixelDepth
pub fn pixelDepth(self: Screen) i32 {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("pixelDepth", i32);
}

/// Returns `true` if the device has multiple screens (`screen.isExtended`).
/// https://developer.mozilla.org/en-US/docs/Web/API/Screen/isExtended
pub fn isExtended(self: Screen) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("isExtended", bool);
}

/// Copies `screen.orientation.type` (e.g. `"landscape-primary"`) into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Screen/orientation
pub fn orientationType(self: Screen, buf: []u8) []u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(buf.len > 0);
    const ori = self.handle.get("orientation", zjb.Handle);
    if (ori.isNull()) {
        ori.release();
        return "";
    }
    defer ori.release();
    const type_h = ori.get("type", zjb.Handle);
    defer type_h.release();
    if (type_h.isNull()) return "";
    return webapi.String.readHandle(type_h, buf);
}
