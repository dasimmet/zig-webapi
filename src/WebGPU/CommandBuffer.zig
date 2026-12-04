//! Type-safe wrapper for `GPUCommandBuffer` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUCommandBuffer

// 1. Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const types = @import("types.zig");

// 2. Shortcuts on imports
const CommandBuffer = @This();
const zjb = webapi.zjb;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": CommandBuffer = .{ .handle = .null };

// 7. Public functions
/// Wraps a non-null JS `GPUCommandBuffer` handle.
pub fn fromHandle(handle: zjb.Handle) CommandBuffer {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: CommandBuffer) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: CommandBuffer) void {
    self.handle.release();
}

/// Copies `commandBuffer.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCommandBuffer/label
pub fn label(self: CommandBuffer, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `commandBuffer.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCommandBuffer/label
pub fn setLabel(self: CommandBuffer, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

// 8. Extra classes
/// Descriptor passed to `CommandEncoder.finish` (`GPUCommandBufferDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCommandEncoder/finish
pub const Descriptor = struct {
    label: ?[]const u8 = null,

    /// Converts this descriptor into a JS `GPUCommandBufferDescriptor` handle.
    pub fn toHandle(self: Descriptor) zjb.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        return obj;
    }
};
