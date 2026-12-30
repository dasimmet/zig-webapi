//! Type-safe wrapper for `GPURenderBundleEncoder` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPURenderBundleEncoder

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const BindGroup = @import("BindGroup.zig");
const Buffer = @import("Buffer.zig");
const RenderBundle = @import("RenderBundle.zig");
const RenderPipeline = @import("RenderPipeline.zig");
const types = @import("types.zig");

// Shortcuts on imports
const RenderBundleEncoder = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": RenderBundleEncoder = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `GPURenderBundleEncoder` handle.
pub fn fromHandle(handle: webapi.Handle) RenderBundleEncoder {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: RenderBundleEncoder) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: RenderBundleEncoder) void {
    self.handle.release();
}

/// Copies `encoder.label` into `buf`.
pub fn label(self: RenderBundleEncoder, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `encoder.label`.
pub fn setLabel(self: RenderBundleEncoder, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

/// Sets the active `RenderPipeline`.
pub fn setPipeline(self: RenderBundleEncoder, pipeline: RenderPipeline) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!pipeline.isNull());
    self.handle.call("setPipeline", .{pipeline.handle}, void);
}

/// Binds a `BindGroup` at `index` with optional dynamic buffer offsets.
pub fn setBindGroup(
    self: RenderBundleEncoder,
    index: u32,
    bind_group: ?BindGroup,
    dynamic_offsets: []const u32,
) void {
    std.debug.assert(!self.handle.isNull());
    const bg_h: webapi.Handle = if (bind_group) |bg| bg.handle else .null;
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

/// Binds a vertex `Buffer` to `slot`.
pub fn setVertexBuffer(
    self: RenderBundleEncoder,
    slot: u32,
    buffer: ?Buffer,
    offset: u64,
    size_bytes: ?u64,
) void {
    std.debug.assert(!self.handle.isNull());
    const buf_h: webapi.Handle = if (buffer) |b| b.handle else .null;
    if (size_bytes) |sz| {
        self.handle.call(
            "setVertexBuffer",
            .{ types.jsNum(slot), buf_h, types.jsNum(offset), types.jsNum(sz) },
            void,
        );
    } else {
        self.handle.call(
            "setVertexBuffer",
            .{ types.jsNum(slot), buf_h, types.jsNum(offset) },
            void,
        );
    }
}

/// Binds an index `Buffer` with the given `IndexFormat`.
pub fn setIndexBuffer(
    self: RenderBundleEncoder,
    buffer: Buffer,
    index_format: types.IndexFormat,
    offset: u64,
    size_bytes: ?u64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!buffer.isNull());
    if (size_bytes) |sz| {
        self.handle.call("setIndexBuffer", .{
            buffer.handle,
            webapi.constTagName(index_format),
            types.jsNum(offset),
            types.jsNum(sz),
        }, void);
    } else {
        self.handle.call("setIndexBuffer", .{
            buffer.handle,
            webapi.constTagName(index_format),
            types.jsNum(offset),
        }, void);
    }
}

/// Records a non-indexed draw call.
pub fn draw(
    self: RenderBundleEncoder,
    vertex_count: u32,
    instance_count: u32,
    first_vertex: u32,
    first_instance: u32,
) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("draw", .{
        types.jsNum(vertex_count),
        types.jsNum(instance_count),
        types.jsNum(first_vertex),
        types.jsNum(first_instance),
    }, void);
}

/// Records an indexed draw call.
pub fn drawIndexed(
    self: RenderBundleEncoder,
    index_count: u32,
    instance_count: u32,
    first_index: u32,
    base_vertex: i32,
    first_instance: u32,
) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("drawIndexed", .{
        types.jsNum(index_count),
        types.jsNum(instance_count),
        types.jsNum(first_index),
        base_vertex,
        types.jsNum(first_instance),
    }, void);
}

/// Records an indirect draw call.
pub fn drawIndirect(
    self: RenderBundleEncoder,
    indirect_buffer: Buffer,
    indirect_offset: u64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!indirect_buffer.isNull());
    self.handle.call(
        "drawIndirect",
        .{ indirect_buffer.handle, types.jsNum(indirect_offset) },
        void,
    );
}

/// Records an indirect indexed draw call.
pub fn drawIndexedIndirect(
    self: RenderBundleEncoder,
    indirect_buffer: Buffer,
    indirect_offset: u64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!indirect_buffer.isNull());
    self.handle.call(
        "drawIndexedIndirect",
        .{ indirect_buffer.handle, types.jsNum(indirect_offset) },
        void,
    );
}

/// Pushes a named GPU debug group.
pub fn pushDebugGroup(self: RenderBundleEncoder, group_label: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(group_label);
    defer s.release();
    self.handle.call("pushDebugGroup", .{s}, void);
}

/// Pops the current GPU debug group.
pub fn popDebugGroup(self: RenderBundleEncoder) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("popDebugGroup", .{}, void);
}

/// Inserts a GPU debug marker.
pub fn insertDebugMarker(
    self: RenderBundleEncoder,
    marker_label: []const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(marker_label);
    defer s.release();
    self.handle.call("insertDebugMarker", .{s}, void);
}

/// Completes recording and returns an owned `RenderBundle`.
/// Caller must `.release()` the returned `RenderBundle`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderBundleEncoder/finish
pub fn finish(
    self: RenderBundleEncoder,
    descriptor: ?RenderBundle.Descriptor,
) RenderBundle {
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
    return RenderBundle.fromHandle(h);
}

// Extra classes
/// Descriptor passed to `Device.createRenderBundleEncoder`
/// (`GPURenderBundleEncoderDescriptor`).
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    color_formats: []const ?types.TextureFormat,
    depth_stencil_format: ?types.TextureFormat = null,
    sample_count: u32 = 1,
    depth_read_only: bool = false,
    stencil_read_only: bool = false,

    /// Converts this descriptor into a JS `GPURenderBundleEncoderDescriptor` handle.
    pub fn toHandle(self: Descriptor) webapi.Handle {
        std.debug.assert(self.sample_count >= 1);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        types.setOptStr(obj, "label", self.label);
        const arr = zjb.global("Array").new(.{});
        defer arr.release();
        for (self.color_formats) |maybe_fmt| {
            if (maybe_fmt) |fmt| {
                arr.call("push", .{webapi.constTagName(fmt)}, void);
            } else {
                arr.call("push", .{webapi.Handle.null}, void);
            }
        }
        obj.set("colorFormats", arr);
        if (self.depth_stencil_format) |dsf| {
            obj.set("depthStencilFormat", webapi.constTagName(dsf));
        }
        types.setU32(obj, "sampleCount", self.sample_count);
        if (self.depth_read_only) obj.set("depthReadOnly", true);
        if (self.stencil_read_only) obj.set("stencilReadOnly", true);
        return obj;
    }
};
