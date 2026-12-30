//! Type-safe wrapper for `GPUBindGroupLayout` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUBindGroupLayout

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const types = @import("types.zig");

// Shortcuts on imports
const BindGroupLayout = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": BindGroupLayout = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `GPUBindGroupLayout` handle.
pub fn fromHandle(handle: webapi.Handle) BindGroupLayout {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: BindGroupLayout) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: BindGroupLayout) void {
    self.handle.release();
}

/// Copies `layout.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBindGroupLayout/label
pub fn label(self: BindGroupLayout, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `layout.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBindGroupLayout/label
pub fn setLabel(self: BindGroupLayout, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

// Extra classes
/// Buffer binding layout (`GPUBufferBindingLayout`).
pub const BufferBindingLayout = struct {
    type: types.BufferBindingType = .uniform,
    has_dynamic_offset: bool = false,
    min_binding_size: u64 = 0,

    /// Converts this layout into a JS `GPUBufferBindingLayout` handle.
    pub fn toHandle(self: BufferBindingLayout) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        obj.set("type", webapi.constTagName(self.type));
        if (self.has_dynamic_offset) {
            obj.set("hasDynamicOffset", true);
        }
        if (self.min_binding_size > 0) {
            types.setU64(obj, "minBindingSize", self.min_binding_size);
        }
        return obj;
    }
};

/// Sampler binding layout (`GPUSamplerBindingLayout`).
pub const SamplerBindingLayout = struct {
    type: types.SamplerBindingType = .filtering,

    /// Converts this layout into a JS `GPUSamplerBindingLayout` handle.
    pub fn toHandle(self: SamplerBindingLayout) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        obj.set("type", webapi.constTagName(self.type));
        return obj;
    }
};

/// Sampled texture binding layout (`GPUTextureBindingLayout`).
pub const TextureBindingLayout = struct {
    sample_type: types.TextureSampleType = .float,
    view_dimension: types.TextureViewDimension = .@"2d",
    multisampled: bool = false,

    /// Converts this layout into a JS `GPUTextureBindingLayout` handle.
    pub fn toHandle(self: TextureBindingLayout) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        obj.set("sampleType", webapi.constTagName(self.sample_type));
        obj.set("viewDimension", webapi.constTagName(self.view_dimension));
        if (self.multisampled) {
            obj.set("multisampled", true);
        }
        return obj;
    }
};

/// Storage texture binding layout (`GPUStorageTextureBindingLayout`).
pub const StorageTextureBindingLayout = struct {
    access: types.StorageTextureAccess = .@"write-only",
    format: types.TextureFormat,
    view_dimension: types.TextureViewDimension = .@"2d",

    /// Converts this layout into a JS `GPUStorageTextureBindingLayout` handle.
    pub fn toHandle(self: StorageTextureBindingLayout) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        obj.set("access", webapi.constTagName(self.access));
        obj.set("format", webapi.constTagName(self.format));
        obj.set("viewDimension", webapi.constTagName(self.view_dimension));
        return obj;
    }
};

/// Single entry in a `BindGroupLayout` (`GPUBindGroupLayoutEntry`).
pub const Entry = struct {
    binding: u32,
    visibility: u32,
    buffer: ?BufferBindingLayout = null,
    sampler: ?SamplerBindingLayout = null,
    texture: ?TextureBindingLayout = null,
    storage_texture: ?StorageTextureBindingLayout = null,

    /// Converts this entry into a JS `GPUBindGroupLayoutEntry` handle.
    pub fn toHandle(self: Entry) webapi.Handle {
        std.debug.assert(self.visibility != 0);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        types.setU32(obj, "binding", self.binding);
        types.setU32(obj, "visibility", self.visibility);
        if (self.buffer) |b| {
            const h = b.toHandle();
            defer h.release();
            obj.set("buffer", h);
        }
        if (self.sampler) |s| {
            const h = s.toHandle();
            defer h.release();
            obj.set("sampler", h);
        }
        if (self.texture) |t| {
            const h = t.toHandle();
            defer h.release();
            obj.set("texture", h);
        }
        if (self.storage_texture) |st| {
            const h = st.toHandle();
            defer h.release();
            obj.set("storageTexture", h);
        }
        return obj;
    }
};

/// Descriptor passed to `Device.createBindGroupLayout` (`GPUBindGroupLayoutDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createBindGroupLayout
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    entries: []const Entry,

    /// Converts this descriptor into a JS `GPUBindGroupLayoutDescriptor` handle.
    pub fn toHandle(self: Descriptor) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        const arr = zjb.global("Array").new(.{});
        defer arr.release();
        for (self.entries) |entry| {
            const e_h = entry.toHandle();
            defer e_h.release();
            arr.call("push", .{e_h}, void);
        }
        obj.set("entries", arr);
        return obj;
    }
};
