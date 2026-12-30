//! InputEvent Web API interface notifying the user of editable content changes.
//! Used by `"input"` and `"beforeinput"` listeners (inherits from `UIEvent` ->
//! `Event`).
//! https://developer.mozilla.org/en-US/docs/Web/API/InputEvent

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const Event = @import("../Event.zig");

// Shortcuts on imports
const InputEvent = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": InputEvent = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS InputEvent handle.
pub fn fromHandle(handle: webapi.Handle) InputEvent {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Views a base Event handle as an InputEvent.
pub fn fromEvent(ev: Event) InputEvent {
    std.debug.assert(!ev.isNull());
    std.debug.assert(@backingInt(ev.handle) != 0);
    return fromHandle(ev.handle);
}

/// Returns a base Event view over this InputEvent.
pub fn asEvent(self: InputEvent) Event {
    return Event.fromHandle(self.handle);
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: InputEvent) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle when owned.
pub fn release(self: InputEvent) void {
    self.handle.release();
}

/// Cancels the default browser action if the event is cancelable.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/preventDefault
pub fn preventDefault(self: InputEvent) void {
    self.asEvent().preventDefault();
}

/// Prevents further propagation of the InputEvent.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/stopPropagation
pub fn stopPropagation(self: InputEvent) void {
    self.asEvent().stopPropagation();
}

/// Copies the inserted characters into `buf`, or returns `null` if none.
/// https://developer.mozilla.org/en-US/docs/Web/API/InputEvent/data
pub fn data(self: InputEvent, buf: []u8) ?[]u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(buf.len > 0);
    const data_h = self.handle.get("data", webapi.Handle);
    defer data_h.release();
    if (data_h.isNull()) return null;
    return webapi.String.readHandle(data_h, buf);
}

/// Allocates and returns the inserted characters (`event.data`), or `null` if
/// none.
/// https://developer.mozilla.org/en-US/docs/Web/API/InputEvent/data
pub fn dataAlloc(
    self: InputEvent,
    allocator: std.mem.Allocator,
) !?[]u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const data_h = self.handle.get("data", webapi.Handle);
    defer data_h.release();
    if (data_h.isNull()) return null;
    return try webapi.String.readHandleAlloc(allocator, data_h);
}

/// Writes `event.data` into `writer` (e.g. via `std.Io.Writer.Allocating`),
/// returning `true` if `event.data` was present or `false` if null/undefined.
/// https://developer.mozilla.org/en-US/docs/Web/API/InputEvent/data
pub fn dataWriter(
    self: InputEvent,
    writer: *std.Io.Writer,
) std.Io.Writer.Error!bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const data_h = self.handle.get("data", webapi.Handle);
    if (data_h.isNull()) {
        data_h.release();
        return false;
    }
    defer data_h.release();
    try webapi.String.readHandleWriter(data_h, writer);
    return true;
}

/// Copies the type of change for editable content into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/InputEvent/inputType
pub fn inputType(self: InputEvent, buf: []u8) []u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(buf.len > 0);
    const type_h = self.handle.get("inputType", webapi.Handle);
    defer type_h.release();
    return webapi.String.readHandle(type_h, buf);
}

/// Returns `true` if the event is fired after `compositionstart` and before
/// `compositionend`.
/// https://developer.mozilla.org/en-US/docs/Web/API/InputEvent/isComposing
pub fn isComposing(self: InputEvent) bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("isComposing", bool);
}
