//! ImageBitmap Web API interface and `createImageBitmap()` entry points.
//! https://developer.mozilla.org/en-US/docs/Web/API/ImageBitmap

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");

// Shortcuts on imports
const ImageBitmap = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": ImageBitmap = .{ .handle = .null };

// Public functions
/// Returns `true` if `createImageBitmap` is available in the global scope.
pub fn isSupported() bool {
    const fn_h = zjb.ConstHandle.global.get("createImageBitmap", webapi.Handle);
    defer fn_h.release();
    return !fn_h.isNull();
}

/// Wraps a non-null JS `ImageBitmap` handle.
pub fn fromHandle(handle: webapi.Handle) ImageBitmap {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: ImageBitmap) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: ImageBitmap) void {
    self.handle.release();
}

/// Returns the bitmap width in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/ImageBitmap/width
pub fn width(self: ImageBitmap) u32 {
    std.debug.assert(!self.handle.isNull());
    const raw = self.handle.get("width", i32);
    return if (raw > 0) @intCast(raw) else 0;
}

/// Returns the bitmap height in CSS pixels.
/// https://developer.mozilla.org/en-US/docs/Web/API/ImageBitmap/height
pub fn height(self: ImageBitmap) u32 {
    std.debug.assert(!self.handle.isNull());
    const raw = self.handle.get("height", i32);
    return if (raw > 0) @intCast(raw) else 0;
}

/// Disposes all graphical resources associated with this bitmap.
/// https://developer.mozilla.org/en-US/docs/Web/API/ImageBitmap/close
pub fn close(self: ImageBitmap) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("close", .{}, void);
}

/// Decodes `source` (`Blob`, `Image`, `HTMLCanvasElement`, `OffscreenCanvas`,
/// `ImageData`, or raw `webapi.Handle`) into an `ImageBitmap` asynchronously via
/// `globalThis.createImageBitmap`. Caller must `.release()` the Promise.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/createImageBitmap
pub fn create(source: anytype) webapi.Promise.Typed(ImageBitmap) {
    const src_h = handleOf(source);
    const p = zjb.ConstHandle.global.call(
        "createImageBitmap",
        .{src_h},
        webapi.Handle,
    );
    std.debug.assert(!p.isNull());
    return .fromHandle(p);
}

/// Decodes sub-rectangle `(sx, sy, sw, sh)` of `source` into an
/// `ImageBitmap` asynchronously via `globalThis.createImageBitmap`.
/// Caller must `.release()` the Promise.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/createImageBitmap
pub fn createRect(
    source: anytype,
    sx: f64,
    sy: f64,
    sw: f64,
    sh: f64,
) webapi.Promise.Typed(ImageBitmap) {
    const src_h = handleOf(source);
    const p = zjb.ConstHandle.global.call(
        "createImageBitmap",
        .{ src_h, sx, sy, sw, sh },
        webapi.Handle,
    );
    std.debug.assert(!p.isNull());
    return .fromHandle(p);
}

// Private declarations
fn handleOf(source: anytype) webapi.Handle {
    const T = @TypeOf(source);
    if (T == webapi.Handle) {
        std.debug.assert(!source.isNull());
        return source;
    }
    if (@hasField(T, "handle")) {
        std.debug.assert(!source.handle.isNull());
        return source.handle;
    }
    @compileError("expected webapi.Handle or wrapper struct with .handle field");
}
