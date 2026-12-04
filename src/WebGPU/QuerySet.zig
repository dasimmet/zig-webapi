//! Type-safe wrapper for `GPUQuerySet` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUQuerySet

// 1. Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const types = @import("types.zig");

// 2. Shortcuts on imports
const QuerySet = @This();
const zjb = webapi.zjb;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": QuerySet = .{ .handle = .null };

// 7. Public functions
/// Wraps a non-null JS `GPUQuerySet` handle.
pub fn fromHandle(handle: zjb.Handle) QuerySet {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: QuerySet) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: QuerySet) void {
    self.handle.release();
}

/// Destroys the GPU query set (`querySet.destroy`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUQuerySet/destroy
pub fn destroy(self: QuerySet) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("destroy", .{}, void);
}

/// Returns `querySet.type`, or `null` if unknown.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUQuerySet/type
pub fn queryType(self: QuerySet) ?types.QueryType {
    std.debug.assert(!self.handle.isNull());
    var buf: [16]u8 = undefined;
    const s = types.readStringProp(self.handle, "type", &buf);
    return std.meta.stringToEnum(types.QueryType, s);
}

/// Returns the number of queries in this `QuerySet` (`querySet.count`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUQuerySet/count
pub fn count(self: QuerySet) u32 {
    return types.readU32Prop(self.handle, "count");
}

/// Copies `querySet.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUQuerySet/label
pub fn label(self: QuerySet, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `querySet.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUQuerySet/label
pub fn setLabel(self: QuerySet, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

// 8. Extra classes
/// Descriptor passed to `Device.createQuerySet` (`GPUQuerySetDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createQuerySet
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    query_type: types.QueryType,
    count: u32,

    /// Converts this descriptor into a JS `GPUQuerySetDescriptor` handle.
    pub fn toHandle(self: Descriptor) zjb.Handle {
        std.debug.assert(self.count > 0);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        types.setOptStr(obj, "label", self.label);
        obj.set("type", webapi.constTagName(self.query_type));
        types.setU32(obj, "count", self.count);
        return obj;
    }
};
