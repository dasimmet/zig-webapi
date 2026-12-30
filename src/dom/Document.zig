//! Document Web API interface representing web pages loaded in the browser.
//! https://developer.mozilla.org/en-US/docs/Web/API/Document

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const CSSStyleDeclaration = @import("CSSStyleDeclaration.zig");
const Element = @import("Element.zig");
const Window = @import("Window.zig");

// Shortcuts on imports
const Document = @This();
const dom = webapi.dom;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Document = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `Document` handle.
pub fn fromHandle(handle: webapi.Handle) Document {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: Document) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Document) void {
    self.handle.release();
}

/// Reads JS property `field` as `RetType`.
pub fn get(
    self: Document,
    comptime field: []const u8,
    RetType: type,
) RetType {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    return self.handle.get(field, RetType);
}

/// Sets JS property `field` to `value`.
pub fn set(self: Document, comptime field: []const u8, value: anytype) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    return self.handle.set(field, value);
}

/// Views this Document handle as an Element interface.
pub fn asElement(self: Document) Element {
    return Element.fromHandle(self.handle);
}

/// Returns the `<body>` or `<frameset>` Element of the document.
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/body
pub fn body(self: Document) ?Element {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const b = self.handle.get("body", webapi.Handle);
    if (b.isNull()) {
        b.release();
        return null;
    }
    return Element.fromHandle(b);
}

/// Returns the root Element (`<html>`) of the document.
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/documentElement
pub fn documentElement(self: Document) Element {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return Element.fromHandle(self.handle.get("documentElement", webapi.Handle));
}

/// Returns the currently focused Element in the document, or null.
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/activeElement
pub fn activeElement(self: Document) ?Element {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const el = self.handle.get("activeElement", webapi.Handle);
    if (el.isNull()) return null;
    return Element.fromHandle(el);
}

/// Finds an Element in the document matching `id`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/getElementById
pub fn getElementById(self: Document, comptime id: []const u8) ?Element {
    return self.asElement().getElementById(id);
}

/// Returns the first Element matching CSS `selector`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/querySelector
pub fn querySelector(
    self: Document,
    comptime selector: []const u8,
) ?Element {
    return self.asElement().querySelector(selector);
}

/// Returns the Window object associated with the document, or null.
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/defaultView
pub fn defaultView(self: Document) ?Window {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const view_h = self.handle.get("defaultView", webapi.Handle);
    if (view_h.isNull()) {
        view_h.release();
        return null;
    }
    return Window.fromHandle(view_h);
}

/// Returns resolved CSS styles for `element` via `defaultView` (or global
/// window when `defaultView` is null).
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/getComputedStyle
pub fn getComputedStyle(
    self: Document,
    element: Element,
    pseudo_elt: ?[]const u8,
) CSSStyleDeclaration {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!element.handle.isNull());
    if (self.defaultView()) |view| {
        defer view.release();
        return view.getComputedStyle(element, pseudo_elt);
    }
    return dom.window().getComputedStyle(element, pseudo_elt);
}

/// Returns an iterator over all Elements matching CSS `selector`.
pub fn querySelectorAll(self: Document, selector: []const u8) Element.Iterator {
    return self.asElement().querySelectorAll(selector);
}

/// Creates and returns a new HTML Element with tag name `tag`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/createElement
pub fn createElement(self: Document, comptime tag: []const u8) Element {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(tag.len > 0);
    const tag_str = zjb.constString(tag);
    return Element.fromHandle(
        self.handle.call("createElement", .{tag_str}, webapi.Handle),
    );
}

/// Creates and returns an Element with the specified namespace URI and tag name
/// (e.g. `"http://www.w3.org/2000/svg"`, `"svg"`).
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/createElementNS
pub fn createElementNS(
    self: Document,
    comptime namespace_uri: []const u8,
    comptime qualified_name: []const u8,
) Element {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(namespace_uri.len > 0);
    std.debug.assert(qualified_name.len > 0);
    return Element.fromHandle(
        self.handle.call(
            "createElementNS",
            .{
                zjb.constString(namespace_uri),
                zjb.constString(qualified_name),
            },
            webapi.Handle,
        ),
    );
}

/// Sets `textContent` on the element identified by `id` if it exists.
pub fn setElemText(
    self: Document,
    comptime id: []const u8,
    text: []const u8,
) void {
    const get_elem = self.getElementById(id);
    if (get_elem) |elem| {
        defer elem.release();
        const s_txt = zjb.string(text);
        defer s_txt.release();
        elem.set("textContent", s_txt);
    }
}

/// Sets `title` on the element identified by `id` if it exists.
pub fn setElemTitle(
    self: Document,
    comptime id: []const u8,
    title: []const u8,
) void {
    const get_elem = self.getElementById(id);
    if (get_elem) |elem| {
        defer elem.release();
        const s_title = zjb.string(title);
        defer s_title.release();
        elem.set("title", s_title);
    }
}

/// Sets CSS `style.display` on the element identified by `id` if it exists.
pub fn setElemDisplay(
    self: Document,
    comptime id: []const u8,
    display: []const u8,
) void {
    const get_elem = self.getElementById(id);
    if (get_elem) |elem| {
        defer elem.release();
        const st = elem.get("style", webapi.Handle);
        defer st.release();
        const s_disp = zjb.string(display);
        defer s_disp.release();
        st.set("display", s_disp);
    }
}

/// Attaches a context-bound listener receiving `webapi.Event.EventFor(event)`.
pub fn addEventListener(
    self: Document,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) void {
    self.asElement().addEventListener(event, Context, ctx, f);
}

/// Returns `true` if fullscreen mode is available (`document.fullscreenEnabled`).
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/fullscreenEnabled
pub fn fullscreenEnabled(self: Document) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("fullscreenEnabled", bool);
}

/// Returns the `Element` currently displayed in fullscreen mode, or `null`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/fullscreenElement
pub fn fullscreenElement(self: Document) ?Element {
    std.debug.assert(!self.handle.isNull());
    const el = self.handle.get("fullscreenElement", webapi.Handle);
    if (el.isNull()) {
        el.release();
        return null;
    }
    return Element.fromHandle(el);
}

/// Requests that the user agent exit fullscreen mode.
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/exitFullscreen
pub fn exitFullscreen(self: Document) webapi.Promise.Typed(void) {
    std.debug.assert(!self.handle.isNull());
    const p = self.handle.call("exitFullscreen", .{}, webapi.Handle);
    std.debug.assert(!p.isNull());
    return .fromHandle(p);
}

/// Attaches an owned-handle typed listener receiving
/// `webapi.Event.EventFor(event)`.
pub fn addEventListenerOwned(
    self: Document,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) void {
    self.asElement().addEventListenerOwned(event, Context, ctx, f);
}

/// Attaches a context-bound listener and returns its owned JS listener handle
/// for later removal with `removeEventListener`. Caller must `.release()` it.
pub fn addEventListenerRemovable(
    self: Document,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) webapi.Handle {
    return self.asElement().addEventListenerRemovable(event, Context, ctx, f);
}

/// Like `addEventListenerRemovable`, transferring event handle ownership to
/// `f`. Caller must `.release()` the returned listener handle.
pub fn addEventListenerOwnedRemovable(
    self: Document,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) webapi.Handle {
    return self.asElement().addEventListenerOwnedRemovable(
        event,
        Context,
        ctx,
        f,
    );
}

/// Removes a listener previously attached via `addEventListenerRemovable`.
/// Does not release `listener_h`.
pub fn removeEventListener(
    self: Document,
    comptime event: []const u8,
    listener_h: webapi.Handle,
) void {
    self.asElement().removeEventListener(event, listener_h);
}

/// Copies the document's `title` property into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/title
pub fn getTitle(self: Document, buf: []u8) []u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(buf.len > 0);
    const title_h = self.handle.get("title", webapi.Handle);
    defer title_h.release();
    if (title_h.isNull()) return "";
    return webapi.String.readHandle(title_h, buf);
}

/// Allocates and returns the document's `title` property.
/// https://developer.mozilla.org/en-US/docs/Web/API/Document/title
pub fn getTitleAlloc(
    self: Document,
    allocator: std.mem.Allocator,
) ![]u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const title_h = self.handle.get("title", webapi.Handle);
    defer title_h.release();
    return webapi.String.readHandleAlloc(allocator, title_h);
}
