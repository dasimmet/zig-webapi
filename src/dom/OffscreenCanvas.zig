//! OffscreenCanvas Web API interface allowing off-screen rendering on the main
//! thread or in Web Workers.
//! https://developer.mozilla.org/en-US/docs/Web/API/OffscreenCanvas

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const ImageBitmap = @import("ImageBitmap.zig");

// Shortcuts on imports
const OffscreenCanvas = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": OffscreenCanvas = .{ .handle = .null };

// Types
/// Options accepted by `OffscreenCanvas.convertToBlob`.
/// https://developer.mozilla.org/en-US/docs/Web/API/OffscreenCanvas/convertToBlob
pub const ConvertToBlobOptions = struct {
    type: ?[]const u8 = null,
    quality: ?f64 = null,

    /// Serializes options to a JS dictionary handle. Caller must `.release()`.
    pub fn toHandle(self: ConvertToBlobOptions) webapi.Handle {
        const obj = webapi.Object.init();
        if (self.type) |t| {
            const s = zjb.string(t);
            defer s.release();
            obj.set("type", s);
        }
        if (self.quality) |q| {
            obj.set("quality", q);
        }
        return obj.handle;
    }
};

// init
/// Creates a new `OffscreenCanvas` with dimensions `(w, h)`.
/// Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/OffscreenCanvas/OffscreenCanvas
pub fn init(w: u32, h: u32) OffscreenCanvas {
    const handle = zjb.global("OffscreenCanvas").new(.{
        @as(f64, @floatFromInt(w)),
        @as(f64, @floatFromInt(h)),
    });
    std.debug.assert(!handle.isNull());
    return fromHandle(handle);
}

// Public functions
/// Returns `true` if `OffscreenCanvas` is available in the global scope.
pub fn isSupported() bool {
    const cls = zjb.ConstHandle.global.get("OffscreenCanvas", webapi.Handle);
    defer cls.release();
    return !cls.isNull();
}

/// Wraps a non-null JS `OffscreenCanvas` handle.
pub fn fromHandle(handle: webapi.Handle) OffscreenCanvas {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: OffscreenCanvas) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: OffscreenCanvas) void {
    self.handle.release();
}

/// Returns the canvas width in pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/OffscreenCanvas/width
pub fn width(self: OffscreenCanvas) u32 {
    std.debug.assert(!self.handle.isNull());
    const raw = self.handle.get("width", i32);
    return if (raw > 0) @intCast(raw) else 0;
}

/// Sets the canvas width in pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/OffscreenCanvas/width
pub fn setWidth(self: OffscreenCanvas, value: u32) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("width", @as(f64, @floatFromInt(value)));
}

/// Returns the canvas height in pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/OffscreenCanvas/height
pub fn height(self: OffscreenCanvas) u32 {
    std.debug.assert(!self.handle.isNull());
    const raw = self.handle.get("height", i32);
    return if (raw > 0) @intCast(raw) else 0;
}

/// Sets the canvas height in pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/OffscreenCanvas/height
pub fn setHeight(self: OffscreenCanvas, value: u32) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("height", @as(f64, @floatFromInt(value)));
}

/// Acquires a rendering context handle for `context_id` (e.g. `"2d"`,
/// `"webgl2"`, `"webgpu"`). Caller must `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/OffscreenCanvas/getContext
pub fn getContext(
    self: OffscreenCanvas,
    comptime context_id: []const u8,
) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    return self.handle.call(
        "getContext",
        .{zjb.constString(context_id)},
        webapi.Handle,
    );
}

/// Acquires a `"2d"` rendering context wrapped as `CanvasRenderingContext2D`.
/// Returns `error.Canvas2DNotSupported` if unavailable.
pub fn getContext2D(
    self: OffscreenCanvas,
) !webapi.CanvasRenderingContext2D {
    const h = self.getContext("2d");
    if (h.isNull()) return error.Canvas2DNotSupported;
    return webapi.CanvasRenderingContext2D.fromHandle(h);
}

/// Encodes the canvas into a `Blob` asynchronously. Caller must `.release()`
/// the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/OffscreenCanvas/convertToBlob
pub fn convertToBlob(
    self: OffscreenCanvas,
    options: ?ConvertToBlobOptions,
) webapi.Promise.Typed(webapi.Blob) {
    std.debug.assert(!self.handle.isNull());
    const p = if (options) |opt| blk: {
        const opt_h = opt.toHandle();
        defer opt_h.release();
        break :blk self.handle.call("convertToBlob", .{opt_h}, webapi.Handle);
    } else self.handle.call("convertToBlob", .{}, webapi.Handle);
    std.debug.assert(!p.isNull());
    return .fromHandle(p);
}

/// Creates an `ImageBitmap` from the most recently rendered image and resets
/// the canvas contents. Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/OffscreenCanvas/transferToImageBitmap
pub fn transferToImageBitmap(self: OffscreenCanvas) ImageBitmap {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.call("transferToImageBitmap", .{}, webapi.Handle);
    if (h.isNull()) return .null;
    return ImageBitmap.fromHandle(h);
}
