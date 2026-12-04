//! Type-safe wrapper for `GPUTextureView` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUTextureView

// 1. Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const types = @import("types.zig");

// 2. Shortcuts on imports
const TextureView = @This();
const zjb = webapi.zjb;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": TextureView = .{ .handle = .null };

// 7. Public functions
/// Wraps a non-null JS `GPUTextureView` handle.
pub fn fromHandle(handle: zjb.Handle) TextureView {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: TextureView) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: TextureView) void {
    self.handle.release();
}

/// Copies `view.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTextureView/label
pub fn label(self: TextureView, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `view.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTextureView/label
pub fn setLabel(self: TextureView, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

// 8. Extra classes
/// Texture view creation descriptor (`GPUTextureViewDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/createView
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    format: ?types.TextureFormat = null,
    dimension: ?types.TextureViewDimension = null,
    aspect: ?types.TextureAspect = null,
    base_mip_level: u32 = 0,
    mip_level_count: ?u32 = null,
    base_array_layer: u32 = 0,
    array_layer_count: ?u32 = null,

    /// Converts this descriptor into a JS `GPUTextureViewDescriptor` handle.
    pub fn toHandle(self: Descriptor) zjb.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        if (self.format) |fmt| obj.set("format", webapi.constTagName(fmt));
        if (self.dimension) |dim| {
            obj.set("dimension", webapi.constTagName(dim));
        }
        if (self.aspect) |asp| obj.set("aspect", webapi.constTagName(asp));
        if (self.base_mip_level != 0) {
            types.setU32(obj, "baseMipLevel", self.base_mip_level);
        }
        if (self.mip_level_count) |mlc| {
            types.setU32(obj, "mipLevelCount", mlc);
        }
        if (self.base_array_layer != 0) {
            types.setU32(obj, "baseArrayLayer", self.base_array_layer);
        }
        if (self.array_layer_count) |alc| {
            types.setU32(obj, "arrayLayerCount", alc);
        }
        return obj;
    }
};
