//! HTMLIFrameElement Web API interface representing an `<iframe>` element.
//! https://developer.mozilla.org/en-US/docs/Web/API/HTMLIFrameElement

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const CSSStyleDeclaration = @import("CSSStyleDeclaration.zig");
const Document = @import("Document.zig");
const Element = @import("Element.zig");
const Window = @import("Window.zig");

// Shortcuts on imports
const HTMLIFrameElement = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": HTMLIFrameElement = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS HTMLIFrameElement handle.
pub fn fromHandle(handle: webapi.Handle) HTMLIFrameElement {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Views a generic Element wrapper as an HTMLIFrameElement.
pub fn fromElement(el: Element) HTMLIFrameElement {
    return fromHandle(el.handle);
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: HTMLIFrameElement) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: HTMLIFrameElement) void {
    self.handle.release();
}

/// Views this HTMLIFrameElement handle as a base Element.
pub fn asElement(self: HTMLIFrameElement) Element {
    return Element.fromHandle(self.handle);
}

/// Returns the inline CSSStyleDeclaration for this iframe.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLElement/style
pub fn style(self: HTMLIFrameElement) CSSStyleDeclaration {
    return self.asElement().style();
}

/// Sets the `src` URL property of the iframe from a Zig string.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLIFrameElement/src
pub fn setSrc(self: HTMLIFrameElement, url: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const url_s = zjb.string(url);
    defer url_s.release();
    self.handle.set("src", url_s);
}

/// Sets the `src` URL property of the iframe from an existing JS string handle.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLIFrameElement/src
pub fn setSrcHandle(self: HTMLIFrameElement, url: webapi.Handle) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.set("src", url);
}

/// Copies the `src` URL property of the iframe into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLIFrameElement/src
pub fn getSrc(self: HTMLIFrameElement, buf: []u8) []u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(buf.len > 0);
    const src_h = self.handle.get("src", webapi.Handle);
    defer src_h.release();
    if (src_h.isNull()) return "";
    return webapi.String.readHandle(src_h, buf);
}

/// Allocates and returns the `src` URL property of the iframe.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLIFrameElement/src
pub fn getSrcAlloc(
    self: HTMLIFrameElement,
    allocator: std.mem.Allocator,
) ![]u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const src_h = self.handle.get("src", webapi.Handle);
    defer src_h.release();
    return webapi.String.readHandleAlloc(allocator, src_h);
}

/// Returns the Document object inside the iframe, or null if unavailable.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLIFrameElement/contentDocument
pub fn contentDocument(self: HTMLIFrameElement) ?Document {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const doc_h = self.handle.get("contentDocument", webapi.Handle);
    if (doc_h.isNull()) {
        doc_h.release();
        return null;
    }
    return Document.fromHandle(doc_h);
}

/// Returns the Window object inside the iframe, or null if unavailable.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLIFrameElement/contentWindow
pub fn contentWindow(self: HTMLIFrameElement) ?Window {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const win_h = self.handle.get("contentWindow", webapi.Handle);
    if (win_h.isNull()) {
        win_h.release();
        return null;
    }
    return Window.fromHandle(win_h);
}

/// Attaches a context-bound listener receiving `webapi.Event.EventFor(event)`.
pub fn addEventListener(
    self: HTMLIFrameElement,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) void {
    self.asElement().addEventListener(event, Context, ctx, f);
}

/// Attaches an owned-handle typed listener receiving
/// `webapi.Event.EventFor(event)`.
pub fn addEventListenerOwned(
    self: HTMLIFrameElement,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) void {
    self.asElement().addEventListenerOwned(event, Context, ctx, f);
}
