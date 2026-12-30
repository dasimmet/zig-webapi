//! Type-safe wrapper for `GPUCanvasContext` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUCanvasContext

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const Device = @import("Device.zig");
const Texture = @import("Texture.zig");
const types = @import("types.zig");

// Shortcuts on imports
const CanvasContext = @This();
const Element = webapi.dom.Element;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": CanvasContext = .{ .handle = .null };

// Public functions
/// Acquires a `"webgpu"` rendering context from a `<canvas>` DOM `Element`,
/// or returns `.null` if WebGPU canvas context is unavailable.
/// Caller must `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/getContext
pub fn fromCanvas(canvas_el: Element) CanvasContext {
    std.debug.assert(!canvas_el.isNull());
    const h = canvas_el.handle.call(
        "getContext",
        .{zjb.constString("webgpu")},
        webapi.Handle,
    );
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return fromHandle(h);
}

/// Wraps a non-null JS `GPUCanvasContext` handle.
pub fn fromHandle(handle: webapi.Handle) CanvasContext {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: CanvasContext) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: CanvasContext) void {
    self.handle.release();
}

/// Configures the swap chain for presentation (`context.configure`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCanvasContext/configure
pub fn configure(self: CanvasContext, config: Configuration) void {
    std.debug.assert(!self.handle.isNull());
    const cfg_h = config.toHandle();
    defer cfg_h.release();
    self.handle.call("configure", .{cfg_h}, void);
}

/// Removes the current canvas configuration (`context.unconfigure`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCanvasContext/unconfigure
pub fn unconfigure(self: CanvasContext) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("unconfigure", .{}, void);
}

/// Returns the current swap-chain `Texture` (`context.getCurrentTexture`).
/// Caller must `.release()` the returned `Texture`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCanvasContext/getCurrentTexture
pub fn getCurrentTexture(self: CanvasContext) Texture {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.call("getCurrentTexture", .{}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return Texture.fromHandle(h);
}

/// Returns the associated `<canvas>` `Element` (`context.canvas`).
/// Caller must `.release()` the returned `Element`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCanvasContext/canvas
pub fn canvas(self: CanvasContext) Element {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.get("canvas", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return Element.fromHandle(h);
}

// Extra classes
/// Swap-chain configuration passed to `CanvasContext.configure`
/// (`GPUCanvasConfiguration`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCanvasContext/configure
pub const Configuration = struct {
    device: Device,
    format: types.TextureFormat,
    usage: u32 = types.TextureUsage.RENDER_ATTACHMENT,
    view_formats: []const types.TextureFormat = &.{},
    alpha_mode: types.CanvasAlphaMode = .@"opaque",

    /// Converts this configuration into a JS `GPUCanvasConfiguration` handle.
    pub fn toHandle(self: Configuration) webapi.Handle {
        std.debug.assert(!self.device.isNull());
        std.debug.assert(self.usage != 0);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        obj.set("device", self.device.handle);
        obj.set("format", webapi.constTagName(self.format));
        types.setU32(obj, "usage", self.usage);
        if (self.view_formats.len > 0) {
            const arr = zjb.global("Array").new(.{});
            defer arr.release();
            for (self.view_formats) |vf| {
                arr.call("push", .{webapi.constTagName(vf)}, void);
            }
            obj.set("viewFormats", arr);
        }
        obj.set("alphaMode", webapi.constTagName(self.alpha_mode));
        return obj;
    }
};
