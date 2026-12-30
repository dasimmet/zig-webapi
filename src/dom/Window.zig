//! Window Web API interface representing a window containing a DOM document.
//! https://developer.mozilla.org/en-US/docs/Web/API/Window

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const CSSStyleDeclaration = @import("CSSStyleDeclaration.zig");
const Document = @import("Document.zig");
const Element = @import("Element.zig");
const History = @import("History.zig");
const LaunchQueue = @import("LaunchQueue.zig");
const Location = @import("Location.zig");
const MediaQueryList = @import("MediaQueryList.zig");
const Navigator = @import("Navigator.zig");
const Performance = @import("Performance.zig");
const Screen = @import("Screen.zig");
const VisualViewport = @import("VisualViewport.zig");

// Shortcuts on imports
const Window = @This();
const dom = webapi.dom;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Window = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `Window` handle.
pub fn fromHandle(handle: webapi.Handle) Window {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: Window) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Window) void {
    self.handle.release();
}

/// Reads JS property `field` as `RetType`.
pub fn get(
    self: Window,
    comptime field: []const u8,
    RetType: type,
) RetType {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    return self.handle.get(field, RetType);
}

/// Sets JS property `field` to `value`.
pub fn set(self: Window, comptime field: []const u8, value: anytype) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    return self.handle.set(field, value);
}

/// Returns the Document object contained in this window, or null.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/document
pub fn document(self: Window) ?Document {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const doc_h = self.handle.get("document", webapi.Handle);
    if (doc_h.isNull()) {
        doc_h.release();
        return null;
    }
    return Document.fromHandle(doc_h);
}

/// Returns the Location object for the current URL.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/location
pub fn location(self: Window) Location {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return Location.fromHandle(self.handle.get("location", webapi.Handle));
}

/// Returns the session History object for this window.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/history
pub fn history(self: Window) History {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return History.fromHandle(self.handle.get("history", webapi.Handle));
}

/// Returns the Navigator object for user-agent state and capabilities.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/navigator
pub fn navigator(self: Window) Navigator {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return Navigator.fromHandle(self.handle.get("navigator", webapi.Handle));
}

/// Returns the `Screen` object representing display geometry.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/screen
pub fn screen(self: Window) Screen {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const h = self.handle.get("screen", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return Screen.fromHandle(h);
}

/// Decodes a Base64 string via `atob()` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/atob
pub fn atob(_: Window, encoded: []const u8, buf: []u8) []u8 {
    return webapi.js.atob(encoded, buf);
}

/// Encodes a Latin-1 binary string via `btoa()` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/btoa
pub fn btoa(_: Window, binary: []const u8, buf: []u8) []u8 {
    return webapi.js.btoa(binary, buf);
}

/// Returns the Performance timing interface for this window.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/performance
pub fn performance(self: Window) Performance {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const h = self.handle.get("performance", webapi.Handle);
    if (h.isNull()) return .null;
    return Performance.fromHandle(h);
}

/// Returns the VisualViewport object for this window.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/visualViewport
pub fn visualViewport(self: Window) VisualViewport {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const h = self.handle.get("visualViewport", webapi.Handle);
    if (h.isNull()) return .null;
    return VisualViewport.fromHandle(h);
}

/// Returns the LaunchQueue interface if supported by the browser, or null.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/launchQueue
pub fn launchQueue(self: Window) ?LaunchQueue {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const lq_h = self.handle.get("launchQueue", webapi.Handle);
    if (lq_h.isNull()) {
        lq_h.release();
        return null;
    }
    return LaunchQueue.fromHandle(lq_h);
}

/// Returns the interior viewport width in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/innerWidth
pub fn innerWidth(self: Window) i32 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("innerWidth", i32);
}

/// Returns the interior viewport height in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/innerHeight
pub fn innerHeight(self: Window) i32 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("innerHeight", i32);
}

/// Returns the physical-to-CSS pixel ratio for the current display.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/devicePixelRatio
pub fn devicePixelRatio(self: Window) f64 {
    std.debug.assert(@sizeOf(Window) == @sizeOf(webapi.Handle));
    if (self.handle.isNull()) return 1.0;
    const raw = self.handle.get("devicePixelRatio", f64);
    const dpr = if (raw > 0.0) raw else 1.0;
    std.debug.assert(dpr > 0.0);
    return dpr;
}

/// Schedules a callback to run before the next browser repaint.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/requestAnimationFrame
pub fn requestAnimationFrame(
    self: Window,
    callback_handle: webapi.Handle,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!callback_handle.isNull());
    self.handle.call("requestAnimationFrame", .{callback_handle}, void);
}

/// Schedules a one-shot timer callback after `delay_ms` milliseconds.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/setTimeout
pub fn setTimeout(
    self: Window,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context) void,
    delay_ms: i32,
) i32 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(delay_ms >= 0);
    return self.scheduleTimer("setTimeout", Context, ctx, f, delay_ms);
}

/// Cancels a timer previously established by `setTimeout`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/clearTimeout
pub fn clearTimeout(self: Window, timeout_id: i32) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("clearTimeout", .{timeout_id}, void);
}

/// Schedules a recurring interval callback every `interval_ms` ms.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/setInterval
pub fn setInterval(
    self: Window,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context) void,
    interval_ms: i32,
) i32 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(interval_ms >= 0);
    return self.scheduleTimer("setInterval", Context, ctx, f, interval_ms);
}

/// Cancels an interval timer previously established by `setInterval`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/clearInterval
pub fn clearInterval(self: Window, interval_id: i32) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("clearInterval", .{interval_id}, void);
}

/// Evaluates CSS media `query` string and returns a MediaQueryList.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/matchMedia
pub fn matchMedia(self: Window, query: []const u8) MediaQueryList {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(query.len > 0);
    const q_s = zjb.string(query);
    defer q_s.release();
    const mql_h = self.handle.call("matchMedia", .{q_s}, webapi.Handle);
    if (mql_h.isNull()) return .null;
    return MediaQueryList.fromHandle(mql_h);
}

/// Opens `url` in browsing context `target` (e.g. `"_blank"`).
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/open
pub fn open(self: Window, url: []const u8, target: []const u8) Window {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(url.len > 0);
    const url_s = zjb.string(url);
    defer url_s.release();
    const target_s = zjb.string(target);
    defer target_s.release();
    const win_h = self.handle.call("open", .{ url_s, target_s }, webapi.Handle);
    if (win_h.isNull()) return .null;
    return fromHandle(win_h);
}

/// Returns resolved CSS styles for `element` (and optional `pseudo_elt`).
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/getComputedStyle
pub fn getComputedStyle(
    self: Window,
    element: Element,
    pseudo_elt: ?[]const u8,
) CSSStyleDeclaration {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!element.handle.isNull());
    const h = if (pseudo_elt) |pseudo| blk: {
        std.debug.assert(pseudo.len > 0);
        const pseudo_s = zjb.string(pseudo);
        defer pseudo_s.release();
        break :blk self.handle.call(
            "getComputedStyle",
            .{ element.handle, pseudo_s },
            webapi.Handle,
        );
    } else self.handle.call(
        "getComputedStyle",
        .{element.handle},
        webapi.Handle,
    );
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return CSSStyleDeclaration.fromHandle(h);
}

/// Attaches a context-bound listener receiving `webapi.Event.EventFor(event)`.
pub fn addEventListener(
    self: Window,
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
    self: Window,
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

/// Attaches a context-bound listener and returns its owned JS listener handle
/// for later removal with `removeEventListener`. Caller must `.release()` the
/// returned handle when done.
/// https://developer.mozilla.org/en-US/docs/Web/API/EventTarget/addEventListener
pub fn addEventListenerRemovable(
    self: Window,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(event.len > 0);
    return webapi.boundEventListenerTypedHandle(
        Context,
        webapi.Event.EventFor(event),
        event,
        self.handle,
        f,
        ctx,
    );
}

/// Like `addEventListenerRemovable`, transferring ownership of the event
/// handle to `f`. Caller must `.release()` the returned listener handle.
pub fn addEventListenerOwnedRemovable(
    self: Window,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(event.len > 0);
    return webapi.boundEventListenerTypedOwnedHandle(
        Context,
        webapi.Event.EventFor(event),
        event,
        self.handle,
        f,
        ctx,
    );
}

/// Removes a listener previously attached via `addEventListenerRemovable`.
/// Does not release `listener_h`.
/// https://developer.mozilla.org/en-US/docs/Web/API/EventTarget/removeEventListener
pub fn removeEventListener(
    self: Window,
    comptime event: []const u8,
    listener_h: webapi.Handle,
) void {
    webapi.removeEventListener(event, self.handle, listener_h);
}

// Private helpers
/// Wraps `f` through `webapi.boundFunction` and invokes a `Window` timer API.
fn scheduleTimer(
    self: Window,
    comptime method: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context) void,
    ms: i32,
) i32 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@intFromPtr(ctx) != 0 or @sizeOf(Context) == 0);
    std.debug.assert(ms >= 0);

    const Wrapper = struct {
        fn call(inner_ctx: *Context, _: webapi.Handle) void {
            f(inner_ctx);
        }
    };
    const cb = webapi.boundFunction(Context, ctx, &Wrapper.call);
    defer cb.release();
    return self.handle.call(method, .{ cb, ms }, i32);
}
