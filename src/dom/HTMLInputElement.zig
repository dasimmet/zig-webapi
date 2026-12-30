//! HTMLInputElement Web API interface representing an `<input>` element.
//! https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const Element = @import("Element.zig");

// Shortcuts on imports
const HTMLInputElement = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": HTMLInputElement = .{ .handle = .null };

// Public functions
/// Views an `Element` handle as an `HTMLInputElement` without duplicating
/// ownership.
pub fn fromElement(el: Element) HTMLInputElement {
    return fromHandle(el.handle);
}

/// Wraps a non-null JS `HTMLInputElement` handle.
pub fn fromHandle(handle: webapi.Handle) HTMLInputElement {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: HTMLInputElement) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: HTMLInputElement) void {
    self.handle.release();
}

/// Views this `HTMLInputElement` as a generic `Element`.
pub fn asElement(self: HTMLInputElement) Element {
    return Element.fromHandle(self.handle);
}

/// Copies the input `type` (e.g. `"text"`, `"checkbox"`, `"range"`) into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/type
pub fn inputType(self: HTMLInputElement, buf: []u8) []u8 {
    return readStrProp(self.handle, "type", buf);
}

/// Sets the input `type`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/type
pub fn setInputType(self: HTMLInputElement, val: []const u8) void {
    setStrProp(self.handle, "type", val);
}

/// Copies the input `name` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/name
pub fn name(self: HTMLInputElement, buf: []u8) []u8 {
    return readStrProp(self.handle, "name", buf);
}

/// Sets the input `name`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/name
pub fn setName(self: HTMLInputElement, val: []const u8) void {
    setStrProp(self.handle, "name", val);
}

/// Copies the current string `value` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/value
pub fn value(self: HTMLInputElement, buf: []u8) []u8 {
    return readStrProp(self.handle, "value", buf);
}

/// Allocates and returns the current string `value`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/value
pub fn valueAlloc(
    self: HTMLInputElement,
    allocator: std.mem.Allocator,
) ![]u8 {
    std.debug.assert(!self.handle.isNull());
    const v = self.handle.get("value", webapi.Handle);
    defer v.release();
    if (v.isNull()) return try allocator.alloc(u8, 0);
    return webapi.String.readHandleAlloc(allocator, v);
}

/// Writes the current string `value` into `writer`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/value
pub fn valueWriter(
    self: HTMLInputElement,
    writer: *std.Io.Writer,
) std.Io.Writer.Error!bool {
    return self.asElement().getValueWriter(writer);
}

/// Sets the input `value`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/value
pub fn setValue(self: HTMLInputElement, val: []const u8) void {
    setStrProp(self.handle, "value", val);
}

/// Returns the numeric representation (`input.valueAsNumber`).
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/valueAsNumber
pub fn valueAsNumber(self: HTMLInputElement) f64 {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("valueAsNumber", f64);
}

/// Sets the numeric representation (`input.valueAsNumber`).
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/valueAsNumber
pub fn setValueAsNumber(self: HTMLInputElement, val: f64) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("valueAsNumber", val);
}

/// Returns `true` if a checkbox/radio input is checked.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/checked
pub fn checked(self: HTMLInputElement) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("checked", bool);
}

/// Sets the `checked` state of a checkbox/radio input.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/checked
pub fn setChecked(self: HTMLInputElement, val: bool) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("checked", val);
}

/// Returns `true` if the input is disabled.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/disabled
pub fn disabled(self: HTMLInputElement) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("disabled", bool);
}

/// Sets whether the input is disabled.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/disabled
pub fn setDisabled(self: HTMLInputElement, val: bool) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("disabled", val);
}

/// Returns `true` if the input is read-only.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/readOnly
pub fn readOnly(self: HTMLInputElement) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("readOnly", bool);
}

/// Sets whether the input is read-only.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/readOnly
pub fn setReadOnly(self: HTMLInputElement, val: bool) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("readOnly", val);
}

/// Returns `true` if the input is required.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/required
pub fn required(self: HTMLInputElement) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("required", bool);
}

/// Sets whether the input is required.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/required
pub fn setRequired(self: HTMLInputElement, val: bool) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("required", val);
}

/// Copies the input `placeholder` text into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/placeholder
pub fn placeholder(self: HTMLInputElement, buf: []u8) []u8 {
    return readStrProp(self.handle, "placeholder", buf);
}

/// Sets the input `placeholder` text.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/placeholder
pub fn setPlaceholder(self: HTMLInputElement, val: []const u8) void {
    setStrProp(self.handle, "placeholder", val);
}

/// Returns the `File.List` (`input.files`) for `<input type="file">`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/files
pub fn files(self: HTMLInputElement) webapi.File.List {
    return self.asElement().files();
}

/// Sets `input.files` from a `File.List`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/files
pub fn setFiles(self: HTMLInputElement, file_list: webapi.File.List) void {
    self.asElement().setFiles(file_list);
}

/// Returns whether the input satisfies its validation constraints.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/checkValidity
pub fn checkValidity(self: HTMLInputElement) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("checkValidity", .{}, bool);
}

/// Checks validity and reports any constraint failures to the user.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/reportValidity
pub fn reportValidity(self: HTMLInputElement) bool {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call("reportValidity", .{}, bool);
}

/// Sets a custom validation message (`""` clears the error).
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/setCustomValidity
pub fn setCustomValidity(self: HTMLInputElement, message: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(message);
    defer s.release();
    self.handle.call("setCustomValidity", .{s}, void);
}

/// Selects all text inside the input control.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLInputElement/select
pub fn select(self: HTMLInputElement) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("select", .{}, void);
}

/// Attaches a context-bound listener receiving `webapi.Event.EventFor(event)`.
pub fn addEventListener(
    self: HTMLInputElement,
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
    self: HTMLInputElement,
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
    val: []const u8,
) void {
    std.debug.assert(!h.isNull());
    const s = zjb.string(val);
    defer s.release();
    h.set(prop, s);
}
