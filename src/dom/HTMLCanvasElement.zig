//! HTMLCanvasElement Web API interface representing a `<canvas>` element.
//! https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const Element = @import("Element.zig");
const OffscreenCanvas = @import("OffscreenCanvas.zig");

// Shortcuts on imports
const HTMLCanvasElement = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": HTMLCanvasElement = .{ .handle = .null };

// Public functions
/// Views an `Element` handle as an `HTMLCanvasElement` without duplicating
/// ownership.
pub fn fromElement(el: Element) HTMLCanvasElement {
    return fromHandle(el.handle);
}

/// Wraps a non-null JS `HTMLCanvasElement` handle.
pub fn fromHandle(handle: webapi.Handle) HTMLCanvasElement {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: HTMLCanvasElement) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: HTMLCanvasElement) void {
    self.handle.release();
}

/// Views this `HTMLCanvasElement` as a generic `Element`.
pub fn asElement(self: HTMLCanvasElement) Element {
    return Element.fromHandle(self.handle);
}

/// Returns the canvas drawing buffer width in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/width
pub fn width(self: HTMLCanvasElement) u32 {
    std.debug.assert(!self.handle.isNull());
    const raw = self.handle.get("width", i32);
    return if (raw > 0) @intCast(raw) else 0;
}

/// Sets the canvas drawing buffer width in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/width
pub fn setWidth(self: HTMLCanvasElement, value: u32) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("width", @as(f64, @floatFromInt(value)));
}

/// Returns the canvas drawing buffer height in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/height
pub fn height(self: HTMLCanvasElement) u32 {
    std.debug.assert(!self.handle.isNull());
    const raw = self.handle.get("height", i32);
    return if (raw > 0) @intCast(raw) else 0;
}

/// Sets the canvas drawing buffer height in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/height
pub fn setHeight(self: HTMLCanvasElement, value: u32) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("height", @as(f64, @floatFromInt(value)));
}

/// Acquires a rendering context handle for `context_id` (e.g. `"2d"`,
/// `"webgl2"`, `"webgpu"`). Caller must `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/getContext
pub fn getContext(
    self: HTMLCanvasElement,
    comptime context_id: []const u8,
) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call(
        "getContext",
        .{zjb.constString(context_id)},
        webapi.Handle,
    );
}

/// Acquires a `"2d"` `CanvasRenderingContext2D` wrapper.
/// Caller must `.release()`.
pub fn getContext2D(
    self: HTMLCanvasElement,
) !webapi.CanvasRenderingContext2D {
    return webapi.CanvasRenderingContext2D.fromCanvas(self.asElement());
}

/// Encodes the canvas contents into a data URL (`canvas.toDataURL`) and copies
/// the result into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/toDataURL
pub fn toDataURL(
    self: HTMLCanvasElement,
    mime_type: ?[]const u8,
    quality: ?f64,
    buf: []u8,
) []u8 {
    std.debug.assert(buf.len > 0);
    const s = self.toDataURLHandle(mime_type, quality);
    defer s.release();
    if (s.isNull()) return "";
    return webapi.String.readHandle(s, buf);
}

/// Encodes the canvas contents into an allocated data URL string.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/toDataURL
pub fn toDataURLAlloc(
    self: HTMLCanvasElement,
    allocator: std.mem.Allocator,
    mime_type: ?[]const u8,
    quality: ?f64,
) ![]u8 {
    const s = self.toDataURLHandle(mime_type, quality);
    defer s.release();
    if (s.isNull()) return error.NullHandle;
    return webapi.String.readHandleAlloc(allocator, s);
}

/// Encodes the canvas contents into a data URL written to `writer`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/toDataURL
pub fn toDataURLWriter(
    self: HTMLCanvasElement,
    mime_type: ?[]const u8,
    quality: ?f64,
    writer: *std.Io.Writer,
) std.Io.Writer.Error!void {
    const s = self.toDataURLHandle(mime_type, quality);
    defer s.release();
    if (s.isNull()) return;
    try webapi.String.readHandleWriter(s, writer);
}

/// Asynchronously encodes the canvas as a `Blob` (`canvas.toBlob`), passing a
/// borrowed `Blob` handle (released automatically when `f` returns).
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/toBlob
pub fn toBlob(
    self: HTMLCanvasElement,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Blob) void,
    mime_type: ?[]const u8,
    quality: ?f64,
) void {
    self.toBlobWithOwnership(Context, false, ctx, f, mime_type, quality);
}

/// Like `toBlob`, transferring ownership of the `Blob` handle to `f`, which
/// must call `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/toBlob
pub fn toBlobOwned(
    self: HTMLCanvasElement,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Blob) void,
    mime_type: ?[]const u8,
    quality: ?f64,
) void {
    self.toBlobWithOwnership(Context, true, ctx, f, mime_type, quality);
}

/// Transfers control of this canvas to a new `OffscreenCanvas`.
/// Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/transferControlToOffscreen
pub fn transferControlToOffscreen(self: HTMLCanvasElement) OffscreenCanvas {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.call("transferControlToOffscreen", .{}, webapi.Handle);
    if (h.isNull()) return .null;
    return OffscreenCanvas.fromHandle(h);
}

// Private declarations
fn toDataURLHandle(
    self: HTMLCanvasElement,
    mime_type: ?[]const u8,
    quality: ?f64,
) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    if (mime_type) |mime| {
        const m = zjb.string(mime);
        defer m.release();
        if (quality) |q| {
            return self.handle.call("toDataURL", .{ m, q }, webapi.Handle);
        }
        return self.handle.call("toDataURL", .{m}, webapi.Handle);
    }
    return self.handle.call("toDataURL", .{}, webapi.Handle);
}

fn toBlobWithOwnership(
    self: HTMLCanvasElement,
    comptime Context: type,
    comptime owned: bool,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Blob) void,
    mime_type: ?[]const u8,
    quality: ?f64,
) void {
    std.debug.assert(!self.handle.isNull());
    const Wrapper = struct {
        fn call(inner_ctx: *Context, h: webapi.Handle) void {
            if (h.isNull()) {
                f(inner_ctx, .null);
            } else {
                f(inner_ctx, webapi.Blob.fromHandle(h));
            }
        }
    };
    const cb = if (owned)
        webapi.boundFunctionOwned(Context, ctx, &Wrapper.call)
    else
        webapi.boundFunction(Context, ctx, &Wrapper.call);
    defer cb.release();

    if (mime_type) |mime| {
        const m = zjb.string(mime);
        defer m.release();
        if (quality) |q| {
            self.handle.call("toBlob", .{ cb, m, q }, void);
        } else {
            self.handle.call("toBlob", .{ cb, m }, void);
        }
    } else {
        self.handle.call("toBlob", .{cb}, void);
    }
}
