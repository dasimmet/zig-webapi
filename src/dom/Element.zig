//! Element Web API interface representing an element in a Document.
//! https://developer.mozilla.org/en-US/docs/Web/API/Element

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const CSSStyleDeclaration = @import("CSSStyleDeclaration.zig");
const DOMRect = @import("DOMRect.zig");
const HTMLCanvasElement = @import("HTMLCanvasElement.zig");
const HTMLFormElement = @import("HTMLFormElement.zig");
const HTMLIFrameElement = @import("HTMLIFrameElement.zig");
const HTMLInputElement = @import("HTMLInputElement.zig");
const HTMLMediaElement = @import("HTMLMediaElement.zig");
const HTMLVideoElement = @import("HTMLVideoElement.zig");
const TokenList = @import("TokenList.zig");

// Shortcuts on imports
const Element = @This();
const dom = webapi.dom;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Element = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS Element handle.
pub fn fromHandle(handle: webapi.Handle) Element {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Releases the underlying JS handle.
pub fn release(self: Element) void {
    self.handle.release();
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: Element) bool {
    return self.handle.isNull();
}

/// Sets keyboard focus on this element if it can be focused.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLElement/focus
pub fn focus(self: Element) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("focus", .{}, void);
}

/// Finds a descendant element matching `id`.
pub fn getElementById(self: Element, comptime id: []const u8) ?Element {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(id.len > 0);
    const id_str = zjb.constString(id);
    const el = self.handle.call("getElementById", .{id_str}, webapi.Handle);
    if (el.isNull()) return null;
    return fromHandle(el);
}

/// Returns the first descendant element matching CSS `selector`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Element/querySelector
pub fn querySelector(
    self: Element,
    comptime selector: []const u8,
) ?Element {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(selector.len > 0);
    const sel_str = zjb.constString(selector);
    const handle = self.handle.call("querySelector", .{sel_str}, webapi.Handle);
    if (handle.isNull()) return null;
    return fromHandle(handle);
}

/// Returns a NodeList Iterator over all descendants matching `selector`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Element/querySelectorAll
pub fn querySelectorAll(self: Element, selector: []const u8) Iterator {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(selector.len > 0);
    const sel_str = zjb.string(selector);
    defer sel_str.release();
    const iter = self.handle.call("querySelectorAll", .{sel_str}, webapi.Handle);
    return Iterator.fromHandle(iter);
}

/// Reads JS property `field` as `RetType`.
pub fn get(
    self: Element,
    comptime field: []const u8,
    RetType: type,
) RetType {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    return self.handle.get(field, RetType);
}

/// Sets JS property `field` to `value`.
pub fn set(self: Element, comptime field: []const u8, value: anytype) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    return self.handle.set(field, value);
}

/// Returns the inline `CSSStyleDeclaration` for this element.
pub fn style(self: Element) CSSStyleDeclaration {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return CSSStyleDeclaration.fromHandle(self.handle.get("style", webapi.Handle));
}

/// Returns a TokenList (`DOMTokenList`) for manipulating element classes.
/// https://developer.mozilla.org/en-US/docs/Web/API/Element/classList
pub fn classList(self: Element) TokenList {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return TokenList.fromHandle(self.handle.get("classList", webapi.Handle));
}

/// Attaches a context-bound listener receiving `webapi.Event.EventFor(event)`.
pub fn addEventListener(
    self: Element,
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
    self: Element,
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
/// for later removal with `removeEventListener`. Caller must `.release()` it.
/// https://developer.mozilla.org/en-US/docs/Web/API/EventTarget/addEventListener
pub fn addEventListenerRemovable(
    self: Element,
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

/// Like `addEventListenerRemovable`, transferring event handle ownership to
/// `f`. Caller must `.release()` the returned listener handle.
pub fn addEventListenerOwnedRemovable(
    self: Element,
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
    self: Element,
    comptime event: []const u8,
    listener_h: webapi.Handle,
) void {
    webapi.removeEventListener(event, self.handle, listener_h);
}

/// Requests that this element be displayed in fullscreen mode.
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Element/requestFullscreen
pub fn requestFullscreen(self: Element) webapi.Promise.Typed(void) {
    std.debug.assert(!self.handle.isNull());
    const p = self.handle.call("requestFullscreen", .{}, webapi.Handle);
    std.debug.assert(!p.isNull());
    return .fromHandle(p);
}

/// Returns a `DOMRect` describing the element size and viewport position.
/// https://developer.mozilla.org/en-US/docs/Web/API/Element/getBoundingClientRect
pub fn getBoundingClientRect(self: Element) DOMRect {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const h = self.handle.call("getBoundingClientRect", .{}, webapi.Handle);
    return DOMRect.fromHandle(h);
}

/// Appends `child` as the last child node of this element.
pub fn appendChild(self: Element, child: Element) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!child.handle.isNull());
    self.handle.call("appendChild", .{child.handle}, webapi.Handle).release();
}

/// Removes `child` from this element's children.
pub fn removeChild(self: Element, child: Element) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!child.handle.isNull());
    self.handle.call("removeChild", .{child.handle}, webapi.Handle).release();
}

/// Inserts `new_node` immediately before `ref_node` (or at end if null).
pub fn insertBefore(
    self: Element,
    new_node: Element,
    ref_node: ?Element,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!new_node.handle.isNull());
    const ref_h = if (ref_node) |r| r.handle else webapi.Handle.null;
    self.handle.call(
        "insertBefore",
        .{ new_node.handle, ref_h },
        webapi.Handle,
    ).release();
}

/// Returns the first child Element, or null if this element has no children.
pub fn firstChild(self: Element) ?Element {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const fc = self.handle.get("firstChild", webapi.Handle);
    if (fc.isNull()) {
        fc.release();
        return null;
    }
    return fromHandle(fc);
}

/// Removes this element from the DOM tree.
pub fn remove(self: Element) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("remove", .{}, void);
}

/// Simulates a mouse click on this element.
pub fn click(self: Element) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("click", .{}, void);
}

/// Options for `Element.scrollIntoViewOptions`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Element/scrollIntoView
pub const ScrollIntoViewOptions = struct {
    behavior: ?[]const u8 = null,
    block: ?[]const u8 = null,
    inline_align: ?[]const u8 = null,

    /// Converts these options into a JavaScript `ScrollIntoViewOptions` object
    /// handle. Caller must `.release()` the returned handle.
    pub fn toHandle(self: ScrollIntoViewOptions) webapi.Handle {
        const obj = webapi.Object.init();
        if (self.behavior) |b| obj.setString("behavior", b);
        if (self.block) |b| obj.setString("block", b);
        if (self.inline_align) |i| obj.setString("inline", i);
        return obj.handle;
    }
};

/// Selects all text contents in an input or textarea element.
pub fn select(self: Element) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("select", .{}, void);
}

/// Sets the start and end positions of the current text selection in an
/// `<input>` or `<textarea>` element.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/setSelectionRange
pub fn setSelectionRange(self: Element, start: i32, end: i32) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("setSelectionRange", .{ start, end }, void);
}

/// Scrolls the element's ancestor containers into view.
pub fn scrollIntoView(self: Element, align_to_top: bool) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("scrollIntoView", .{align_to_top}, void);
}

/// Scrolls the element into view using an options dictionary
/// (`{ behavior, block, inline }`).
/// https://developer.mozilla.org/en-US/docs/Web/API/Element/scrollIntoView
pub fn scrollIntoViewOptions(
    self: Element,
    options: ScrollIntoViewOptions,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const obj_h = options.toHandle();
    defer obj_h.release();
    self.handle.call("scrollIntoView", .{obj_h}, void);
}

/// Sets attribute `name` on this element to `val`.
pub fn setAttribute(
    self: Element,
    comptime name: []const u8,
    val: []const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(name.len > 0);
    const val_s = zjb.string(val);
    defer val_s.release();
    self.handle.call(
        "setAttribute",
        .{ zjb.constString(name), val_s },
        void,
    );
}

/// Sets runtime attribute `name` on this element to `val`.
pub fn setAttributeDynamic(
    self: Element,
    name: []const u8,
    val: []const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(name.len > 0);
    const name_s = zjb.string(name);
    defer name_s.release();
    const val_s = zjb.string(val);
    defer val_s.release();
    self.handle.call("setAttribute", .{ name_s, val_s }, void);
}

/// Copies attribute `name` value into `buf`, or returns null if absent.
pub fn getAttribute(
    self: Element,
    comptime name: []const u8,
    buf: []u8,
) ?[]u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(name.len > 0);
    const attr_h = self.handle.call(
        "getAttribute",
        .{zjb.constString(name)},
        webapi.Handle,
    );
    if (attr_h.isNull()) {
        attr_h.release();
        return null;
    }
    defer attr_h.release();
    return webapi.String.readHandle(attr_h, buf);
}

/// Allocates and returns attribute `name` value, or null if absent.
pub fn getAttributeAlloc(
    self: Element,
    allocator: std.mem.Allocator,
    comptime name: []const u8,
) !?[]u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(name.len > 0);
    const attr_h = self.handle.call(
        "getAttribute",
        .{zjb.constString(name)},
        webapi.Handle,
    );
    if (attr_h.isNull()) {
        attr_h.release();
        return null;
    }
    defer attr_h.release();
    return try webapi.String.readHandleAlloc(allocator, attr_h);
}

/// Sets `element.innerText` to `text`.
pub fn setInnerText(self: Element, text: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const s = zjb.string(text);
    defer s.release();
    self.handle.set("innerText", s);
}

/// Sets `element.textContent` to `text`.
pub fn setTextContent(self: Element, text: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const s = zjb.string(text);
    defer s.release();
    self.handle.set("textContent", s);
}

/// Sets `element.innerHTML` to `html`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Element/innerHTML
pub fn setInnerHTML(self: Element, html: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const s = zjb.string(html);
    defer s.release();
    self.handle.set("innerHTML", s);
}

/// Allocates and returns `element.innerHTML`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Element/innerHTML
pub fn getInnerHTMLAlloc(self: Element, allocator: std.mem.Allocator) ![]u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const h = self.handle.get("innerHTML", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return allocator.dupe(u8, "");
    }
    defer h.release();
    return try webapi.String.readHandleAlloc(allocator, h);
}

/// Sets `element.className` to `class_name`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Element/className
pub fn setClassName(self: Element, class_name: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const s = zjb.string(class_name);
    defer s.release();
    self.handle.set("className", s);
}

/// Allocates and returns `element.className`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Element/className
pub fn getClassNameAlloc(self: Element, allocator: std.mem.Allocator) ![]u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const h = self.handle.get("className", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return allocator.dupe(u8, "");
    }
    defer h.release();
    return try webapi.String.readHandleAlloc(allocator, h);
}

/// Sets the element's `id` property to `id`.
pub fn setId(self: Element, comptime id: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(id.len > 0);
    self.handle.set("id", zjb.constString(id));
}

/// Allocates and returns the element's `value` property, or null if unset.
pub fn getValueAlloc(
    self: Element,
    allocator: std.mem.Allocator,
) !?[]u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const val_h = self.handle.get("value", webapi.Handle);
    if (val_h.isNull()) {
        val_h.release();
        return null;
    }
    defer val_h.release();
    return try webapi.String.readHandleAlloc(allocator, val_h);
}

/// Writes the element's `value` property into `writer` (e.g. via
/// `std.Io.Writer.Allocating`), returning `true` if a value was present or
/// `false` if null/undefined.
pub fn getValueWriter(
    self: Element,
    writer: *std.Io.Writer,
) std.Io.Writer.Error!bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const val_h = self.handle.get("value", webapi.Handle);
    if (val_h.isNull()) {
        val_h.release();
        return false;
    }
    defer val_h.release();
    try webapi.String.readHandleWriter(val_h, writer);
    return true;
}

/// Sets the element's `value` property to `val`.
pub fn setValue(self: Element, val: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const val_s = zjb.string(val);
    defer val_s.release();
    self.handle.set("value", val_s);
}

/// Parses the element's `value` property as a base-10 signed integer.
pub fn getValueInt(self: Element) ?i32 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const val_h = self.handle.get("value", webapi.Handle);
    if (val_h.isNull()) {
        val_h.release();
        return null;
    }
    defer val_h.release();
    var buf: [16]u8 = undefined;
    const str = webapi.String.readHandle(val_h, &buf);
    return std.fmt.parseInt(i32, str, 10) catch null;
}

/// Returns the `File.List` (`element.files`) for an `<input type="file">`, or
/// `.null`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/files
pub fn files(self: Element) webapi.File.List {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const list_h = self.handle.get("files", webapi.Handle);
    if (list_h.isNull()) {
        list_h.release();
        return .null;
    }
    return webapi.File.List.fromHandle(list_h);
}

/// Assigns `element.files` on an `<input type="file">` from a `File.List`
/// (typically obtained from `DataTransfer.files()`).
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/files
pub fn setFiles(self: Element, file_list: webapi.File.List) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    std.debug.assert(!file_list.isNull());
    self.handle.set("files", file_list.handle);
}

/// Views this Element handle as an HTMLIFrameElement.
pub fn asIFrame(self: Element) HTMLIFrameElement {
    return HTMLIFrameElement.fromElement(self);
}

/// Views this Element handle as an `HTMLCanvasElement` (`<canvas>`).
pub fn asCanvas(self: Element) HTMLCanvasElement {
    return HTMLCanvasElement.fromElement(self);
}

/// Views this Element handle as an `HTMLFormElement` (`<form>`).
pub fn asForm(self: Element) HTMLFormElement {
    return HTMLFormElement.fromElement(self);
}

/// Views this Element handle as an `HTMLInputElement` (`<input>`).
pub fn asInput(self: Element) HTMLInputElement {
    return HTMLInputElement.fromElement(self);
}

/// Views this Element handle as an `HTMLMediaElement` (`<audio>` or `<video>`).
pub fn asMedia(self: Element) HTMLMediaElement {
    return HTMLMediaElement.fromElement(self);
}

/// Views this Element handle as an `HTMLVideoElement` (`<video>`).
pub fn asVideo(self: Element) HTMLVideoElement {
    return HTMLVideoElement.fromElement(self);
}

/// Returns the element's `scrollHeight` in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/Element/scrollHeight
pub fn scrollHeight(self: Element) f64 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("scrollHeight", f64);
}

// Extra classes
/// NodeList iterator over DOM Elements returned by `querySelectorAll`.
/// https://developer.mozilla.org/en-US/docs/Web/API/NodeList
pub const Iterator = struct {
    handle: webapi.Handle,
    len: usize = 0,
    pos: usize = 0,

    pub const @"null": Iterator = .{ .handle = .null };

    /// Wraps a non-null JS `NodeList` handle.
    pub fn fromHandle(handle: webapi.Handle) Iterator {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        const len = handle.get("length", i32);
        return .{
            .handle = handle,
            .len = if (len > 0) @intCast(len) else 0,
        };
    }

    /// Returns true if the underlying JS handle is null or undefined.
    pub fn isNull(self: Iterator) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying NodeList JS handle.
    pub fn release(self: Iterator) void {
        self.handle.release();
    }

    /// Returns the next Element in the NodeList or null when exhausted.
    /// https://developer.mozilla.org/en-US/docs/Web/API/NodeList/item
    pub fn next(self: *Iterator) ?Element {
        std.debug.assert(!self.handle.isNull());
        const cur = self.pos;
        if (cur >= self.len) return null;
        self.pos += 1;
        const el = self.handle.call(
            "item",
            .{@as(i32, @intCast(cur))},
            webapi.Handle,
        );
        if (el.isNull()) return null;
        return Element.fromHandle(el);
    }
};
