//! Type-safe wrapper for `GPUBindGroup` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUBindGroup

// 1. Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const BindGroupLayout = @import("BindGroupLayout.zig");
const Buffer = @import("Buffer.zig");
const Sampler = @import("Sampler.zig");
const TextureView = @import("TextureView.zig");
const types = @import("types.zig");

// 2. Shortcuts on imports
const BindGroup = @This();
const zjb = webapi.zjb;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": BindGroup = .{ .handle = .null };

// 7. Public functions
/// Wraps a non-null JS `GPUBindGroup` handle.
pub fn fromHandle(handle: zjb.Handle) BindGroup {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: BindGroup) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: BindGroup) void {
    self.handle.release();
}

/// Copies `bindGroup.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBindGroup/label
pub fn label(self: BindGroup, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `bindGroup.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBindGroup/label
pub fn setLabel(self: BindGroup, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

// 8. Extra classes
/// Buffer slice bound to a `BindGroup` entry (`GPUBufferBinding`).
pub const BufferBinding = struct {
    buffer: Buffer,
    offset: u64 = 0,
    size: ?u64 = null,

    /// Converts this binding into a JS `GPUBufferBinding` object handle.
    pub fn toHandle(self: BufferBinding) zjb.Handle {
        std.debug.assert(!self.buffer.isNull());
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        obj.set("buffer", self.buffer.handle);
        if (self.offset > 0) {
            types.setU64(obj, "offset", self.offset);
        }
        if (self.size) |sz| {
            types.setU64(obj, "size", sz);
        }
        return obj;
    }
};

/// Resource bound to a `BindGroup` entry (`GPUBindingResource`).
pub const Resource = union(enum) {
    buffer: BufferBinding,
    sampler: Sampler,
    texture_view: TextureView,
    raw: zjb.Handle,
};

/// Single entry in a `BindGroup` (`GPUBindGroupEntry`).
pub const Entry = struct {
    binding: u32,
    resource: Resource,

    /// Converts this entry into a JS `GPUBindGroupEntry` object handle.
    pub fn toHandle(self: Entry) zjb.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setU32(obj, "binding", self.binding);
        switch (self.resource) {
            .buffer => |b| {
                const bh = b.toHandle();
                defer bh.release();
                obj.set("resource", bh);
            },
            .sampler => |s| {
                std.debug.assert(!s.isNull());
                obj.set("resource", s.handle);
            },
            .texture_view => |tv| {
                std.debug.assert(!tv.isNull());
                obj.set("resource", tv.handle);
            },
            .raw => |h| {
                std.debug.assert(!h.isNull());
                obj.set("resource", h);
            },
        }
        return obj;
    }
};

/// Descriptor passed to `Device.createBindGroup` (`GPUBindGroupDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createBindGroup
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    layout: BindGroupLayout,
    entries: []const Entry,

    /// Converts this descriptor into a JS `GPUBindGroupDescriptor` handle.
    pub fn toHandle(self: Descriptor) zjb.Handle {
        std.debug.assert(!self.layout.isNull());
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        types.setOptStr(obj, "label", self.label);
        obj.set("layout", self.layout.handle);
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
