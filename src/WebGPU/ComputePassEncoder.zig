//! Type-safe wrapper for `GPUComputePassEncoder` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUComputePassEncoder

// 1. Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const BindGroup = @import("BindGroup.zig");
const Buffer = @import("Buffer.zig");
const ComputePipeline = @import("ComputePipeline.zig");
const RenderPassEncoder = @import("RenderPassEncoder.zig");
const types = @import("types.zig");

// 2. Shortcuts on imports
const ComputePassEncoder = @This();
const zjb = webapi.zjb;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": ComputePassEncoder = .{ .handle = .null };

// 7. Public functions
/// Wraps a non-null JS `GPUComputePassEncoder` handle.
pub fn fromHandle(handle: zjb.Handle) ComputePassEncoder {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: ComputePassEncoder) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: ComputePassEncoder) void {
    self.handle.release();
}

/// Copies `pass.label` into `buf`.
pub fn label(self: ComputePassEncoder, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `pass.label`.
pub fn setLabel(self: ComputePassEncoder, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

/// Sets the active `ComputePipeline`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUComputePassEncoder/setPipeline
pub fn setPipeline(self: ComputePassEncoder, pipeline: ComputePipeline) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!pipeline.isNull());
    self.handle.call("setPipeline", .{pipeline.handle}, void);
}

/// Binds a `BindGroup` at `index` with optional dynamic buffer offsets.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUComputePassEncoder/setBindGroup
pub fn setBindGroup(
    self: ComputePassEncoder,
    index: u32,
    bind_group: ?BindGroup,
    dynamic_offsets: []const u32,
) void {
    std.debug.assert(!self.handle.isNull());
    const bg_h: zjb.Handle = if (bind_group) |bg| bg.handle else .null;
    if (dynamic_offsets.len > 0) {
        const arr = types.u32ArrayView(dynamic_offsets);
        defer arr.release();
        self.handle.call(
            "setBindGroup",
            .{ types.jsNum(index), bg_h, arr },
            void,
        );
    } else {
        self.handle.call("setBindGroup", .{ types.jsNum(index), bg_h }, void);
    }
}

/// Dispatches compute workgroups (`pass.dispatchWorkgroups`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUComputePassEncoder/dispatchWorkgroups
pub fn dispatchWorkgroups(
    self: ComputePassEncoder,
    workgroup_count_x: u32,
    workgroup_count_y: u32,
    workgroup_count_z: u32,
) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("dispatchWorkgroups", .{
        types.jsNum(workgroup_count_x),
        types.jsNum(workgroup_count_y),
        types.jsNum(workgroup_count_z),
    }, void);
}

/// Dispatches compute workgroups indirectly (`pass.dispatchWorkgroupsIndirect`).
pub fn dispatchWorkgroupsIndirect(
    self: ComputePassEncoder,
    indirect_buffer: Buffer,
    indirect_offset: u64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!indirect_buffer.isNull());
    self.handle.call(
        "dispatchWorkgroupsIndirect",
        .{ indirect_buffer.handle, types.jsNum(indirect_offset) },
        void,
    );
}

/// Pushes a named GPU debug group.
pub fn pushDebugGroup(
    self: ComputePassEncoder,
    group_label: []const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(group_label);
    defer s.release();
    self.handle.call("pushDebugGroup", .{s}, void);
}

/// Pops the current GPU debug group.
pub fn popDebugGroup(self: ComputePassEncoder) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("popDebugGroup", .{}, void);
}

/// Inserts a GPU debug marker.
pub fn insertDebugMarker(
    self: ComputePassEncoder,
    marker_label: []const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(marker_label);
    defer s.release();
    self.handle.call("insertDebugMarker", .{s}, void);
}

/// Ends recording of this compute pass (`pass.end`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUComputePassEncoder/end
pub fn end(self: ComputePassEncoder) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("end", .{}, void);
}

// 8. Extra classes
/// Descriptor passed to `CommandEncoder.beginComputePass` (`GPUComputePassDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCommandEncoder/beginComputePass
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    timestamp_writes: ?RenderPassEncoder.TimestampWrites = null,

    /// Converts this descriptor into a JS `GPUComputePassDescriptor` handle.
    pub fn toHandle(self: Descriptor) zjb.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        if (self.timestamp_writes) |tw| {
            const tw_h = tw.toHandle();
            defer tw_h.release();
            obj.set("timestampWrites", tw_h);
        }
        return obj;
    }
};
