//! Event Web API interface representing an event dispatched in the DOM.
//! Event handles passed to listeners are non-owning views whose lifetime is
//! managed by `webapi.boundEventListener` / `webapi.boundEventListenerTyped`.
//! https://developer.mozilla.org/en-US/docs/Web/API/Event

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

/// PWA install prompt event (`"beforeinstallprompt"`).
pub const BeforeInstallPromptEvent =
    @import("Event/BeforeInstallPromptEvent.zig");
/// Clipboard cut/copy/paste event (`"cut"`, `"copy"`, `"paste"`).
pub const ClipboardEvent = @import("Event/ClipboardEvent.zig");
/// Connection close event (`"close"`).
pub const CloseEvent = @import("Event/CloseEvent.zig");
/// HTML drag-and-drop event (`"drag*"`, `"drop"`).
pub const DragEvent = @import("Event/DragEvent.zig");
/// Runtime or script error event (`"error"` on `Window` / `Worker`).
pub const ErrorEvent = @import("Event/ErrorEvent.zig");
/// Focus transition event (`"focus"`, `"blur"`).
pub const FocusEvent = @import("Event/FocusEvent.zig");
/// WebGPU uncaptured device error event (`"uncapturederror"`).
pub const GPUUncapturedErrorEvent =
    @import("Event/GPUUncapturedErrorEvent.zig");
/// URL fragment change event (`"hashchange"`).
pub const HashChangeEvent = @import("Event/HashChangeEvent.zig");
/// Editable content input event (`"input"`, `"beforeinput"`).
pub const InputEvent = @import("Event/InputEvent.zig");
/// Keyboard interaction event (`"keydown"`, `"keyup"`, `"keypress"`).
pub const KeyboardEvent = @import("Event/KeyboardEvent.zig");
/// CSS media query evaluation change event (`"change"` on `MediaQueryList`).
pub const MediaQueryListEvent = @import("Event/MediaQueryListEvent.zig");
/// MediaStream track addition/removal event (`"addtrack"`, `"removetrack"`).
pub const MediaStreamTrackEvent = @import("Event/MediaStreamTrackEvent.zig");
/// Cross-context message event (`"message"`, `"messageerror"`, `"connect"`).
pub const MessageEvent = @import("Event/MessageEvent.zig");
/// Pointing-device mouse event (`"mouse*"`).
pub const MouseEvent = @import("Event/MouseEvent.zig");
/// Unified mouse/pen/touch pointer event (`"click"`, `"contextmenu"`, `"pointer*"`).
pub const PointerEvent = @import("Event/PointerEvent.zig");
/// Session history navigation event (`"popstate"`).
pub const PopStateEvent = @import("Event/PopStateEvent.zig");
/// WebRTC incoming data channel event (`"datachannel"`).
pub const RTCDataChannelEvent = @import("Event/RTCDataChannelEvent.zig");
/// WebRTC ICE candidate gathering error event (`"icecandidateerror"`).
pub const RTCPeerConnectionIceErrorEvent =
    @import("Event/RTCPeerConnectionIceErrorEvent.zig");
/// WebRTC ICE candidate discovery event (`"icecandidate"`).
pub const RTCPeerConnectionIceEvent =
    @import("Event/RTCPeerConnectionIceEvent.zig");
/// Form submission event (`"submit"`).
pub const SubmitEvent = @import("Event/SubmitEvent.zig");
/// Touch-surface contact event (`"touch*"`).
pub const TouchEvent = @import("Event/TouchEvent.zig");
/// Mouse wheel / trackpad scroll event (`"wheel"`).
pub const WheelEvent = @import("Event/WheelEvent.zig");

// Shortcuts on imports
const Event = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Event = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS Event handle as an Event view.
pub fn fromHandle(handle: webapi.Handle) Event {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: Event) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle when owned.
pub fn release(self: Event) void {
    self.handle.release();
}

/// Cancels the event if it is cancelable, stopping default browser action.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/preventDefault
pub fn preventDefault(self: Event) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const prevent_fn = self.handle.get("preventDefault", webapi.Handle);
    if (!prevent_fn.isNull()) {
        defer prevent_fn.release();
        prevent_fn.call("apply", .{ self.handle, webapi.Handle.null }, void);
    }
}

/// Prevents further propagation of the event in capturing/bubbling phases.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/stopPropagation
pub fn stopPropagation(self: Event) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const stop_fn = self.handle.get("stopPropagation", webapi.Handle);
    if (!stop_fn.isNull()) {
        defer stop_fn.release();
        stop_fn.call("apply", .{ self.handle, webapi.Handle.null }, void);
    }
}

/// Prevents remaining listeners on the same element and parents from running.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/stopImmediatePropagation
pub fn stopImmediatePropagation(self: Event) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const stop_fn = self.handle.get("stopImmediatePropagation", webapi.Handle);
    if (!stop_fn.isNull()) {
        defer stop_fn.release();
        stop_fn.call("apply", .{ self.handle, webapi.Handle.null }, void);
    }
}

/// Returns true if `preventDefault()` has been called on this event.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/defaultPrevented
pub fn defaultPrevented(self: Event) bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("defaultPrevented", bool);
}

/// Returns true if the event bubbles up through the DOM tree.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/bubbles
pub fn bubbles(self: Event) bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("bubbles", bool);
}

/// Returns true if the event's default action can be canceled.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/cancelable
pub fn cancelable(self: Event) bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("cancelable", bool);
}

/// Returns true if the event was generated by user action rather than script.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/isTrusted
pub fn isTrusted(self: Event) bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("isTrusted", bool);
}

/// Returns the event creation timestamp in milliseconds.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/timeStamp
pub fn timeStamp(self: Event) f64 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("timeStamp", f64);
}

/// Copies the event type string (e.g. `"keydown"`, `"click"`) into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/type
pub fn eventType(self: Event, buf: []u8) []u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(buf.len > 0);
    const type_h = self.handle.get("type", webapi.Handle);
    defer type_h.release();
    return webapi.String.readHandle(type_h, buf);
}

/// Returns an owned JS handle to `event.target`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/target
pub fn target(self: Event) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("target", webapi.Handle);
}

/// Returns an owned JS handle to `event.currentTarget`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Event/currentTarget
pub fn currentTarget(self: Event) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("currentTarget", webapi.Handle);
}

/// Maps a DOM event name at compile time to its typed Event wrapper struct.
pub fn EventFor(comptime event_name: []const u8) type {
    @setEvalBranchQuota(10000);
    const mappings = .{
        .{ "keydown", KeyboardEvent },
        .{ "keyup", KeyboardEvent },
        .{ "keypress", KeyboardEvent },
        .{ "paste", ClipboardEvent },
        .{ "copy", ClipboardEvent },
        .{ "cut", ClipboardEvent },
        .{ "drag", DragEvent },
        .{ "dragstart", DragEvent },
        .{ "dragend", DragEvent },
        .{ "dragenter", DragEvent },
        .{ "dragover", DragEvent },
        .{ "dragleave", DragEvent },
        .{ "drop", DragEvent },
        .{ "mousedown", MouseEvent },
        .{ "mousemove", MouseEvent },
        .{ "mouseup", MouseEvent },
        .{ "mouseenter", MouseEvent },
        .{ "mouseleave", MouseEvent },
        .{ "mouseover", MouseEvent },
        .{ "mouseout", MouseEvent },
        .{ "click", PointerEvent },
        .{ "dblclick", PointerEvent },
        .{ "contextmenu", PointerEvent },
        .{ "pointerdown", PointerEvent },
        .{ "pointermove", PointerEvent },
        .{ "pointerup", PointerEvent },
        .{ "pointercancel", PointerEvent },
        .{ "pointerenter", PointerEvent },
        .{ "pointerleave", PointerEvent },
        .{ "pointerover", PointerEvent },
        .{ "pointerout", PointerEvent },
        .{ "wheel", WheelEvent },
        .{ "input", InputEvent },
        .{ "beforeinput", InputEvent },
        .{ "submit", SubmitEvent },
        .{ "hashchange", HashChangeEvent },
        .{ "change", MediaQueryListEvent },
        .{ "touchstart", TouchEvent },
        .{ "touchmove", TouchEvent },
        .{ "touchend", TouchEvent },
        .{ "touchcancel", TouchEvent },
        .{ "focus", FocusEvent },
        .{ "blur", FocusEvent },
        .{ "popstate", PopStateEvent },
        .{ "beforeinstallprompt", BeforeInstallPromptEvent },
        .{ "message", MessageEvent },
        .{ "messageerror", MessageEvent },
        .{ "connect", MessageEvent },
        .{ "close", CloseEvent },
        .{ "icecandidate", RTCPeerConnectionIceEvent },
        .{ "icecandidateerror", RTCPeerConnectionIceErrorEvent },
        .{ "datachannel", RTCDataChannelEvent },
        .{ "addtrack", MediaStreamTrackEvent },
        .{ "removetrack", MediaStreamTrackEvent },
        .{ "uncapturederror", GPUUncapturedErrorEvent },
    };
    inline for (mappings) |entry| {
        if (std.mem.eql(u8, event_name, entry[0])) return entry[1];
    }
    return Event;
}
