//! Type-safe wrapper for `GPUPipelineLayout` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUPipelineLayout

// 1. Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const BindGroupLayout = @import("BindGroupLayout.zig");
const types = @import("types.zig");

// 2. Shortcuts on imports
const PipelineLayout = @This();
const zjb = webapi.zjb;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": PipelineLayout = .{ .handle = .null };

// 7. Public functions
/// Wraps a non-null JS `GPUPipelineLayout` handle.
pub fn fromHandle(handle: zjb.Handle) PipelineLayout {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: PipelineLayout) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: PipelineLayout) void {
    self.handle.release();
}

/// Copies `layout.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUPipelineLayout/label
pub fn label(self: PipelineLayout, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `layout.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUPipelineLayout/label
pub fn setLabel(self: PipelineLayout, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

// 8. Extra classes
/// Descriptor passed to `Device.createPipelineLayout` (`GPUPipelineLayoutDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createPipelineLayout
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    bind_group_layouts: []const BindGroupLayout,

    /// Converts this descriptor into a JS `GPUPipelineLayoutDescriptor` handle.
    pub fn toHandle(self: Descriptor) zjb.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        const arr = zjb.global("Array").new(.{});
        defer arr.release();
        for (self.bind_group_layouts) |bgl| {
            std.debug.assert(!bgl.isNull());
            arr.call("push", .{bgl.handle}, void);
        }
        obj.set("bindGroupLayouts", arr);
        return obj;
    }
};
