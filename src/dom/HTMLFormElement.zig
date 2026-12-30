//! HTMLFormElement Web API interface representing a `<form>` element.
//! https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const Element = @import("Element.zig");
const FormData = @import("FormData.zig");

// Shortcuts on imports
const HTMLFormElement = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": HTMLFormElement = .{ .handle = .null };

// Public functions
/// Views an `Element` handle as an `HTMLFormElement` without duplicating
/// ownership.
pub fn fromElement(el: Element) HTMLFormElement {
    return fromHandle(el.handle);
}

/// Wraps a non-null JS `HTMLFormElement` handle.
pub fn fromHandle(handle: webapi.Handle) HTMLFormElement {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: HTMLFormElement) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: HTMLFormElement) void {
    self.handle.release();
}

/// Views this `HTMLFormElement` as a generic `Element`.
pub fn asElement(self: HTMLFormElement) Element {
    return Element.fromHandle(self.handle);
}

/// Copies the form `action` URL into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/action
pub fn action(self: HTMLFormElement, buf: []u8) []u8 {
    return readStrProp(self.handle, "action", buf);
}

/// Sets the form `action` URL.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/action
pub fn setAction(self: HTMLFormElement, value: []const u8) void {
    setStrProp(self.handle, "action", value);
}

/// Copies the HTTP `method` (e.g. `"get"`, `"post"`) into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/method
pub fn method(self: HTMLFormElement, buf: []u8) []u8 {
    return readStrProp(self.handle, "method", buf);
}

/// Sets the HTTP `method`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/method
pub fn setMethod(self: HTMLFormElement, value: []const u8) void {
    setStrProp(self.handle, "method", value);
}

/// Copies the form `name` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/name
pub fn name(self: HTMLFormElement, buf: []u8) []u8 {
    return readStrProp(self.handle, "name", buf);
}

/// Sets the form `name`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/name
pub fn setName(self: HTMLFormElement, value: []const u8) void {
    setStrProp(self.handle, "name", value);
}

/// Copies the form `enctype` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/enctype
pub fn enctype(self: HTMLFormElement, buf: []u8) []u8 {
    return readStrProp(self.handle, "enctype", buf);
}

/// Sets the form `enctype`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/enctype
pub fn setEnctype(self: HTMLFormElement, value: []const u8) void {
    setStrProp(self.handle, "enctype", value);
}

/// Returns whether native HTML validation is disabled (`noValidate`).
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/noValidate
pub fn noValidate(self: HTMLFormElement) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("noValidate", bool);
}

/// Sets whether native HTML validation is disabled (`noValidate`).
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/noValidate
pub fn setNoValidate(self: HTMLFormElement, value: bool) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("noValidate", value);
}

/// Returns the number of controls in the form (`form.length`).
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/length
pub fn len(self: HTMLFormElement) usize {
    std.debug.assert(!self.handle.isNull());
    const raw = self.handle.get("length", i32);
    return if (raw > 0) @intCast(raw) else 0;
}

/// Returns an owned JS handle to `form.elements` (`HTMLFormControlsCollection`).
/// Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/elements
pub fn elements(self: HTMLFormElement) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("elements", webapi.Handle);
}

/// Constructs a `FormData` snapshot from this form's current controls.
/// Caller must `.release()`.
pub fn formData(self: HTMLFormElement) FormData {
    return FormData.fromForm(self);
}

/// Checks whether all form controls satisfy their constraints.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/checkValidity
pub fn checkValidity(self: HTMLFormElement) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("checkValidity", .{}, bool);
}

/// Checks validity and reports any constraint failures to the user.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/reportValidity
pub fn reportValidity(self: HTMLFormElement) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("reportValidity", .{}, bool);
}

/// Submits the form programmatically without firing `submit` events.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/submit
pub fn submit(self: HTMLFormElement) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("submit", .{}, void);
}

/// Requests form submission (triggering validation and the `submit` event).
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/requestSubmit
pub fn requestSubmit(self: HTMLFormElement, submitter: ?Element) void {
    std.debug.assert(!self.handle.isNull());
    if (submitter) |sub| {
        std.debug.assert(!sub.isNull());
        self.handle.call("requestSubmit", .{sub.handle}, void);
    } else {
        self.handle.call("requestSubmit", .{}, void);
    }
}

/// Resets all controls in the form to their initial values.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLFormElement/reset
pub fn reset(self: HTMLFormElement) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("reset", .{}, void);
}

/// Attaches a context-bound listener receiving `webapi.Event.EventFor(event)`.
pub fn addEventListener(
    self: HTMLFormElement,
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
    self: HTMLFormElement,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) void {
    self.asElement().addEventListenerOwned(event, Context, ctx, f);
}

// Private declarations
fn readStrProp(
    h: webapi.Handle,
    comptime prop: []const u8,
    buf: []u8,
) []u8 {
    std.debug.assert(!h.isNull());
    std.debug.assert(buf.len > 0);
    const s = h.get(prop, webapi.Handle);
    defer s.release();
    if (s.isNull()) return "";
    return webapi.String.readHandle(s, buf);
}

fn setStrProp(
    h: webapi.Handle,
    comptime prop: []const u8,
    value: []const u8,
) void {
    std.debug.assert(!h.isNull());
    const s = zjb.string(value);
    defer s.release();
    h.set(prop, s);
}
