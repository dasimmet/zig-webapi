//! Type-safe wrapper for `GPUCommandEncoder` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUCommandEncoder

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const Buffer = @import("Buffer.zig");
const CommandBuffer = @import("CommandBuffer.zig");
const ComputePassEncoder = @import("ComputePassEncoder.zig");
const QuerySet = @import("QuerySet.zig");
const RenderPassEncoder = @import("RenderPassEncoder.zig");
const types = @import("types.zig");

// Shortcuts on imports
const CommandEncoder = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": CommandEncoder = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `GPUCommandEncoder` handle.
pub fn fromHandle(handle: webapi.Handle) CommandEncoder {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: CommandEncoder) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: CommandEncoder) void {
    self.handle.release();
}

/// Copies `encoder.label` into `buf`.
pub fn label(self: CommandEncoder, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `encoder.label`.
pub fn setLabel(self: CommandEncoder, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

/// Begins a render pass (`encoder.beginRenderPass`).
/// Caller must `.release()` the returned `RenderPassEncoder`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCommandEncoder/beginRenderPass
pub fn beginRenderPass(
    self: CommandEncoder,
    descriptor: RenderPassEncoder.Descriptor,
) RenderPassEncoder {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const h = self.handle.call("beginRenderPass", .{desc_h}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return RenderPassEncoder.fromHandle(h);
}

/// Begins a compute pass (`encoder.beginComputePass`).
/// Caller must `.release()` the returned `ComputePassEncoder`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCommandEncoder/beginComputePass
pub fn beginComputePass(
    self: CommandEncoder,
    descriptor: ?ComputePassEncoder.Descriptor,
) ComputePassEncoder {
    std.debug.assert(!self.handle.isNull());
    const h = if (descriptor) |desc| blk: {
        const desc_h = desc.toHandle();
        defer desc_h.release();
        break :blk self.handle.call("beginComputePass", .{desc_h}, webapi.Handle);
    } else self.handle.call("beginComputePass", .{}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return ComputePassEncoder.fromHandle(h);
}

/// Copies bytes between two `Buffer` objects (`encoder.copyBufferToBuffer`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCommandEncoder/copyBufferToBuffer
pub fn copyBufferToBuffer(
    self: CommandEncoder,
    source: Buffer,
    source_offset: u64,
    destination: Buffer,
    destination_offset: u64,
    size_bytes: u64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!source.isNull());
    std.debug.assert(!destination.isNull());
    self.handle.call("copyBufferToBuffer", .{
        source.handle,
        types.jsNum(source_offset),
        destination.handle,
        types.jsNum(destination_offset),
        types.jsNum(size_bytes),
    }, void);
}

/// Copies texels from a buffer into a texture (`encoder.copyBufferToTexture`).
pub fn copyBufferToTexture(
    self: CommandEncoder,
    source: types.TexelCopyBufferInfo,
    destination: types.TexelCopyTextureInfo,
    copy_size: types.Extent3D,
) void {
    std.debug.assert(!self.handle.isNull());
    const src_h = source.toHandle();
    defer src_h.release();
    const dst_h = destination.toHandle();
    defer dst_h.release();
    const sz_h = copy_size.toHandle();
    defer sz_h.release();
    self.handle.call("copyBufferToTexture", .{ src_h, dst_h, sz_h }, void);
}

/// Copies texels from a texture into a buffer (`encoder.copyTextureToBuffer`).
pub fn copyTextureToBuffer(
    self: CommandEncoder,
    source: types.TexelCopyTextureInfo,
    destination: types.TexelCopyBufferInfo,
    copy_size: types.Extent3D,
) void {
    std.debug.assert(!self.handle.isNull());
    const src_h = source.toHandle();
    defer src_h.release();
    const dst_h = destination.toHandle();
    defer dst_h.release();
    const sz_h = copy_size.toHandle();
    defer sz_h.release();
    self.handle.call("copyTextureToBuffer", .{ src_h, dst_h, sz_h }, void);
}

/// Copies texels between two textures (`encoder.copyTextureToTexture`).
pub fn copyTextureToTexture(
    self: CommandEncoder,
    source: types.TexelCopyTextureInfo,
    destination: types.TexelCopyTextureInfo,
    copy_size: types.Extent3D,
) void {
    std.debug.assert(!self.handle.isNull());
    const src_h = source.toHandle();
    defer src_h.release();
    const dst_h = destination.toHandle();
    defer dst_h.release();
    const sz_h = copy_size.toHandle();
    defer sz_h.release();
    self.handle.call("copyTextureToTexture", .{ src_h, dst_h, sz_h }, void);
}

/// Fills a range of a `Buffer` with zeros (`encoder.clearBuffer`).
pub fn clearBuffer(
    self: CommandEncoder,
    buffer: Buffer,
    offset: u64,
    size_bytes: ?u64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!buffer.isNull());
    if (size_bytes) |sz| {
        self.handle.call(
            "clearBuffer",
            .{ buffer.handle, types.jsNum(offset), types.jsNum(sz) },
            void,
        );
    } else {
        self.handle.call(
            "clearBuffer",
            .{ buffer.handle, types.jsNum(offset) },
            void,
        );
    }
}

/// Resolves query results into `destination` (`encoder.resolveQuerySet`).
pub fn resolveQuerySet(
    self: CommandEncoder,
    query_set: QuerySet,
    first_query: u32,
    query_count: u32,
    destination: Buffer,
    destination_offset: u64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!query_set.isNull());
    std.debug.assert(!destination.isNull());
    self.handle.call("resolveQuerySet", .{
        query_set.handle,
        types.jsNum(first_query),
        types.jsNum(query_count),
        destination.handle,
        types.jsNum(destination_offset),
    }, void);
}

/// Pushes a named GPU debug group.
pub fn pushDebugGroup(self: CommandEncoder, group_label: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(group_label);
    defer s.release();
    self.handle.call("pushDebugGroup", .{s}, void);
}

/// Pops the current GPU debug group.
pub fn popDebugGroup(self: CommandEncoder) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("popDebugGroup", .{}, void);
}

/// Inserts a GPU debug marker.
pub fn insertDebugMarker(self: CommandEncoder, marker_label: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(marker_label);
    defer s.release();
    self.handle.call("insertDebugMarker", .{s}, void);
}

/// Completes command encoding and returns an owned `CommandBuffer`.
/// Caller must `.release()` the returned `CommandBuffer`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCommandEncoder/finish
pub fn finish(
    self: CommandEncoder,
    descriptor: ?CommandBuffer.Descriptor,
) CommandBuffer {
    std.debug.assert(!self.handle.isNull());
    const h = if (descriptor) |desc| blk: {
        const desc_h = desc.toHandle();
        defer desc_h.release();
        break :blk self.handle.call("finish", .{desc_h}, webapi.Handle);
    } else self.handle.call("finish", .{}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return CommandBuffer.fromHandle(h);
}

// Extra classes
/// Descriptor passed to `Device.createCommandEncoder` (`GPUCommandEncoderDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createCommandEncoder
pub const Descriptor = struct {
    label: ?[]const u8 = null,

    /// Converts this descriptor into a JS `GPUCommandEncoderDescriptor` handle.
    pub fn toHandle(self: Descriptor) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        return obj;
    }
};
