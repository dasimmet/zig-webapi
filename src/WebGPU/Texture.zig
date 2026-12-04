//! Type-safe wrapper for `GPUTexture` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture

// 1. Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const TextureView = @import("TextureView.zig");
const types = @import("types.zig");

// 2. Shortcuts on imports
const Texture = @This();
const zjb = webapi.zjb;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": Texture = .{ .handle = .null };

// 7. Public functions
/// Wraps a non-null JS `GPUTexture` handle.
pub fn fromHandle(handle: zjb.Handle) Texture {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Texture) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Texture) void {
    self.handle.release();
}

/// Creates a `TextureView` over this texture (`texture.createView`).
/// Caller must `.release()` the returned `TextureView`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/createView
pub fn createView(
    self: Texture,
    descriptor: ?TextureView.Descriptor,
) TextureView {
    std.debug.assert(!self.handle.isNull());
    const h = if (descriptor) |desc| blk: {
        const desc_h = desc.toHandle();
        defer desc_h.release();
        break :blk self.handle.call("createView", .{desc_h}, zjb.Handle);
    } else self.handle.call("createView", .{}, zjb.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return TextureView.fromHandle(h);
}

/// Destroys the GPU texture (`texture.destroy`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/destroy
pub fn destroy(self: Texture) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("destroy", .{}, void);
}

/// Returns `texture.width` in texels.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/width
pub fn width(self: Texture) u32 {
    return types.readU32Prop(self.handle, "width");
}

/// Returns `texture.height` in texels.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/height
pub fn height(self: Texture) u32 {
    return types.readU32Prop(self.handle, "height");
}

/// Returns `texture.depthOrArrayLayers`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/depthOrArrayLayers
pub fn depthOrArrayLayers(self: Texture) u32 {
    return types.readU32Prop(self.handle, "depthOrArrayLayers");
}

/// Returns `texture.mipLevelCount`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/mipLevelCount
pub fn mipLevelCount(self: Texture) u32 {
    return types.readU32Prop(self.handle, "mipLevelCount");
}

/// Returns `texture.sampleCount`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/sampleCount
pub fn sampleCount(self: Texture) u32 {
    return types.readU32Prop(self.handle, "sampleCount");
}

/// Returns `texture.dimension`, or `null` if unknown.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/dimension
pub fn dimension(self: Texture) ?types.TextureDimension {
    std.debug.assert(!self.handle.isNull());
    var buf: [8]u8 = undefined;
    const s = types.readStringProp(self.handle, "dimension", &buf);
    return std.meta.stringToEnum(types.TextureDimension, s);
}

/// Returns `texture.format`, or `null` if unknown.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/format
pub fn format(self: Texture) ?types.TextureFormat {
    std.debug.assert(!self.handle.isNull());
    var buf: [48]u8 = undefined;
    const s = types.readStringProp(self.handle, "format", &buf);
    return std.meta.stringToEnum(types.TextureFormat, s);
}

/// Returns `texture.usage` bitmask.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/usage
pub fn usage(self: Texture) u32 {
    return types.readU32Prop(self.handle, "usage");
}

/// Copies `texture.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/label
pub fn label(self: Texture, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `texture.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/label
pub fn setLabel(self: Texture, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

// 8. Extra classes
/// Texture creation descriptor (`GPUTextureDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createTexture
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    size: types.Extent3D,
    mip_level_count: u32 = 1,
    sample_count: u32 = 1,
    dimension: types.TextureDimension = .@"2d",
    format: types.TextureFormat,
    usage: u32,
    view_formats: []const types.TextureFormat = &.{},

    /// Converts this descriptor into a JS `GPUTextureDescriptor` handle.
    pub fn toHandle(self: Descriptor) zjb.Handle {
        std.debug.assert(self.usage != 0);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        const size_h = self.size.toHandle();
        defer size_h.release();
        obj.set("size", size_h);
        types.setU32(obj, "mipLevelCount", self.mip_level_count);
        types.setU32(obj, "sampleCount", self.sample_count);
        obj.set("dimension", webapi.constTagName(self.dimension));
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
        return obj;
    }
};
