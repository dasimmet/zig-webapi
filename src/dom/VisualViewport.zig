//! VisualViewport Web API interface representing visual viewport metrics.
//! https://developer.mozilla.org/en-US/docs/Web/API/VisualViewport

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");

// Shortcuts on imports
const VisualViewport = @This();
const dom = webapi.dom;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": VisualViewport = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `VisualViewport` handle.
pub fn fromHandle(handle: webapi.Handle) VisualViewport {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: VisualViewport) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: VisualViewport) void {
    self.handle.release();
}

/// Reads JS property `field` as `RetType`.
pub fn get(
    self: VisualViewport,
    comptime field: []const u8,
    RetType: type,
) RetType {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    return self.handle.get(field, RetType);
}

/// Returns the visual viewport width in CSS pixels.
pub fn width(self: VisualViewport) f32 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("width", f32);
}

/// Returns the visual viewport height in CSS pixels.
pub fn height(self: VisualViewport) f32 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("height", f32);
}

/// Returns the pinch-zoom scale factor applied to the visual viewport.
pub fn scale(self: VisualViewport) f32 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("scale", f32);
}

/// Attaches a context-bound listener receiving `webapi.Event.EventFor(event)`.
pub fn addEventListener(
    self: VisualViewport,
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
    self: VisualViewport,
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
