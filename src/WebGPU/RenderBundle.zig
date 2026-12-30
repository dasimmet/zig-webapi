//! Type-safe wrapper for `GPURenderBundle` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPURenderBundle

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const types = @import("types.zig");

// Shortcuts on imports
const RenderBundle = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": RenderBundle = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `GPURenderBundle` handle.
pub fn fromHandle(handle: webapi.Handle) RenderBundle {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: RenderBundle) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: RenderBundle) void {
    self.handle.release();
}

/// Copies `bundle.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderBundle/label
pub fn label(self: RenderBundle, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `bundle.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderBundle/label
pub fn setLabel(self: RenderBundle, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

// Extra classes
/// Descriptor passed to `RenderBundleEncoder.finish` (`GPURenderBundleDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderBundleEncoder/finish
pub const Descriptor = struct {
    label: ?[]const u8 = null,

    /// Converts this descriptor into a JS `GPURenderBundleDescriptor` handle.
    pub fn toHandle(self: Descriptor) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        return obj;
    }
};
