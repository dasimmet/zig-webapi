//! Type-safe wrapper for `GPUSampler` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUSampler

// 1. Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const types = @import("types.zig");

// 2. Shortcuts on imports
const Sampler = @This();
const zjb = webapi.zjb;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": Sampler = .{ .handle = .null };

// 7. Public functions
/// Wraps a non-null JS `GPUSampler` handle.
pub fn fromHandle(handle: zjb.Handle) Sampler {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Sampler) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Sampler) void {
    self.handle.release();
}

/// Copies `sampler.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUSampler/label
pub fn label(self: Sampler, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `sampler.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUSampler/label
pub fn setLabel(self: Sampler, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

// 8. Extra classes
/// Sampler creation descriptor (`GPUSamplerDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createSampler
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    address_mode_u: types.AddressMode = .@"clamp-to-edge",
    address_mode_v: types.AddressMode = .@"clamp-to-edge",
    address_mode_w: types.AddressMode = .@"clamp-to-edge",
    mag_filter: types.FilterMode = .nearest,
    min_filter: types.FilterMode = .nearest,
    mipmap_filter: types.MipmapFilterMode = .nearest,
    lod_min_clamp: f32 = 0.0,
    lod_max_clamp: f32 = 32.0,
    compare: ?types.CompareFunction = null,
    max_anisotropy: u16 = 1,

    /// Converts this descriptor into a JS `GPUSamplerDescriptor` handle.
    pub fn toHandle(self: Descriptor) zjb.Handle {
        std.debug.assert(self.max_anisotropy >= 1);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        types.setOptStr(obj, "label", self.label);
        obj.set("addressModeU", webapi.constTagName(self.address_mode_u));
        obj.set("addressModeV", webapi.constTagName(self.address_mode_v));
        obj.set("addressModeW", webapi.constTagName(self.address_mode_w));
        obj.set("magFilter", webapi.constTagName(self.mag_filter));
        obj.set("minFilter", webapi.constTagName(self.min_filter));
        obj.set("mipmapFilter", webapi.constTagName(self.mipmap_filter));
        obj.set("lodMinClamp", self.lod_min_clamp);
        obj.set("lodMaxClamp", self.lod_max_clamp);
        if (self.compare) |cmp| {
            obj.set("compare", webapi.constTagName(cmp));
        }
        types.setU32(obj, "maxAnisotropy", self.max_anisotropy);
        return obj;
    }
};
