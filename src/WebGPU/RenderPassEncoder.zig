//! Type-safe wrapper for `GPURenderPassEncoder` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPURenderPassEncoder

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const BindGroup = @import("BindGroup.zig");
const Buffer = @import("Buffer.zig");
const QuerySet = @import("QuerySet.zig");
const RenderBundle = @import("RenderBundle.zig");
const RenderPipeline = @import("RenderPipeline.zig");
const TextureView = @import("TextureView.zig");
const types = @import("types.zig");

// Shortcuts on imports
const RenderPassEncoder = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": RenderPassEncoder = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `GPURenderPassEncoder` handle.
pub fn fromHandle(handle: webapi.Handle) RenderPassEncoder {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: RenderPassEncoder) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: RenderPassEncoder) void {
    self.handle.release();
}

/// Copies `pass.label` into `buf`.
pub fn label(self: RenderPassEncoder, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `pass.label`.
pub fn setLabel(self: RenderPassEncoder, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

/// Sets the active `RenderPipeline`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderPassEncoder/setPipeline
pub fn setPipeline(self: RenderPassEncoder, pipeline: RenderPipeline) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!pipeline.isNull());
    self.handle.call("setPipeline", .{pipeline.handle}, void);
}

/// Binds a `BindGroup` at `index` with optional dynamic buffer offsets.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderPassEncoder/setBindGroup
pub fn setBindGroup(
    self: RenderPassEncoder,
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
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderPassEncoder/setVertexBuffer
pub fn setVertexBuffer(
    self: RenderPassEncoder,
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

/// Binds an index `Buffer` with `index_format`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderPassEncoder/setIndexBuffer
pub fn setIndexBuffer(
    self: RenderPassEncoder,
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

/// Records a non-indexed draw call (`pass.draw`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderPassEncoder/draw
pub fn draw(
    self: RenderPassEncoder,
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

/// Records an indexed draw call (`pass.drawIndexed`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderPassEncoder/drawIndexed
pub fn drawIndexed(
    self: RenderPassEncoder,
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

/// Records an indirect draw call (`pass.drawIndirect`).
pub fn drawIndirect(
    self: RenderPassEncoder,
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

/// Records an indirect indexed draw call (`pass.drawIndexedIndirect`).
pub fn drawIndexedIndirect(
    self: RenderPassEncoder,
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

/// Sets the viewport transform (`pass.setViewport`).
pub fn setViewport(
    self: RenderPassEncoder,
    x: f32,
    y: f32,
    width: f32,
    height: f32,
    min_depth: f32,
    max_depth: f32,
) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call(
        "setViewport",
        .{ x, y, width, height, min_depth, max_depth },
        void,
    );
}

/// Sets the scissor rectangle (`pass.setScissorRect`).
pub fn setScissorRect(
    self: RenderPassEncoder,
    x: u32,
    y: u32,
    width: u32,
    height: u32,
) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("setScissorRect", .{
        types.jsNum(x),
        types.jsNum(y),
        types.jsNum(width),
        types.jsNum(height),
    }, void);
}

/// Sets the constant blend color (`pass.setBlendConstant`).
pub fn setBlendConstant(self: RenderPassEncoder, color: types.Color) void {
    std.debug.assert(!self.handle.isNull());
    const c_h = color.toHandle();
    defer c_h.release();
    self.handle.call("setBlendConstant", .{c_h}, void);
}

/// Sets the stencil reference value (`pass.setStencilReference`).
pub fn setStencilReference(self: RenderPassEncoder, reference: u32) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("setStencilReference", .{types.jsNum(reference)}, void);
}

/// Begins an occlusion query at `query_index` (`pass.beginOcclusionQuery`).
pub fn beginOcclusionQuery(self: RenderPassEncoder, query_index: u32) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call(
        "beginOcclusionQuery",
        .{types.jsNum(query_index)},
        void,
    );
}

/// Ends the active occlusion query (`pass.endOcclusionQuery`).
pub fn endOcclusionQuery(self: RenderPassEncoder) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("endOcclusionQuery", .{}, void);
}

/// Executes pre-recorded `RenderBundle` commands (`pass.executeBundles`).
pub fn executeBundles(
    self: RenderPassEncoder,
    bundles: []const RenderBundle,
) void {
    std.debug.assert(!self.handle.isNull());
    const arr = zjb.global("Array").new(.{});
    defer arr.release();
    for (bundles) |bundle| {
        std.debug.assert(!bundle.isNull());
        arr.call("push", .{bundle.handle}, void);
    }
    self.handle.call("executeBundles", .{arr}, void);
}

/// Pushes a named GPU debug group.
pub fn pushDebugGroup(self: RenderPassEncoder, group_label: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(group_label);
    defer s.release();
    self.handle.call("pushDebugGroup", .{s}, void);
}

/// Pops the current GPU debug group.
pub fn popDebugGroup(self: RenderPassEncoder) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("popDebugGroup", .{}, void);
}

/// Inserts a GPU debug marker.
pub fn insertDebugMarker(
    self: RenderPassEncoder,
    marker_label: []const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(marker_label);
    defer s.release();
    self.handle.call("insertDebugMarker", .{s}, void);
}

/// Ends recording of this render pass (`pass.end`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderPassEncoder/end
pub fn end(self: RenderPassEncoder) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("end", .{}, void);
}

// Extra classes
/// Render pass color attachment (`GPURenderPassColorAttachment`).
pub const ColorAttachment = struct {
    view: TextureView,
    depth_slice: ?u32 = null,
    resolve_target: ?TextureView = null,
    clear_value: ?types.Color = null,
    load_op: types.LoadOp = .clear,
    store_op: types.StoreOp = .store,

    /// Converts this attachment into a JS `GPURenderPassColorAttachment` handle.
    pub fn toHandle(self: ColorAttachment) webapi.Handle {
        std.debug.assert(!self.view.isNull());
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        obj.set("view", self.view.handle);
        if (self.depth_slice) |ds| types.setU32(obj, "depthSlice", ds);
        if (self.resolve_target) |rt| {
            std.debug.assert(!rt.isNull());
            obj.set("resolveTarget", rt.handle);
        }
        if (self.clear_value) |cv| {
            const cv_h = cv.toHandle();
            defer cv_h.release();
            obj.set("clearValue", cv_h);
        }
        obj.set("loadOp", webapi.constTagName(self.load_op));
        obj.set("storeOp", webapi.constTagName(self.store_op));
        return obj;
    }
};

/// Render pass depth/stencil attachment (`GPURenderPassDepthStencilAttachment`).
pub const DepthStencilAttachment = struct {
    view: TextureView,
    depth_clear_value: ?f32 = null,
    depth_load_op: ?types.LoadOp = null,
    depth_store_op: ?types.StoreOp = null,
    depth_read_only: bool = false,
    stencil_clear_value: u32 = 0,
    stencil_load_op: ?types.LoadOp = null,
    stencil_store_op: ?types.StoreOp = null,
    stencil_read_only: bool = false,

    /// Converts this attachment into a JS object handle.
    pub fn toHandle(self: DepthStencilAttachment) webapi.Handle {
        std.debug.assert(!self.view.isNull());
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        obj.set("view", self.view.handle);
        if (self.depth_clear_value) |dcv| obj.set("depthClearValue", dcv);
        if (self.depth_load_op) |dlo| {
            obj.set("depthLoadOp", webapi.constTagName(dlo));
        }
        if (self.depth_store_op) |dso| {
            obj.set("depthStoreOp", webapi.constTagName(dso));
        }
        if (self.depth_read_only) obj.set("depthReadOnly", true);
        if (self.stencil_clear_value != 0) {
            types.setU32(obj, "stencilClearValue", self.stencil_clear_value);
        }
        if (self.stencil_load_op) |slo| {
            obj.set("stencilLoadOp", webapi.constTagName(slo));
        }
        if (self.stencil_store_op) |sso| {
            obj.set("stencilStoreOp", webapi.constTagName(sso));
        }
        if (self.stencil_read_only) obj.set("stencilReadOnly", true);
        return obj;
    }
};

/// Timestamp query writes configuration (`GPURenderPassTimestampWrites`).
pub const TimestampWrites = struct {
    query_set: QuerySet,
    beginning_of_pass_write_index: ?u32 = null,
    end_of_pass_write_index: ?u32 = null,

    /// Converts this configuration into a JS object handle.
    pub fn toHandle(self: TimestampWrites) webapi.Handle {
        std.debug.assert(!self.query_set.isNull());
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        obj.set("querySet", self.query_set.handle);
        if (self.beginning_of_pass_write_index) |idx| {
            types.setU32(obj, "beginningOfPassWriteIndex", idx);
        }
        if (self.end_of_pass_write_index) |idx| {
            types.setU32(obj, "endOfPassWriteIndex", idx);
        }
        return obj;
    }
};

/// Descriptor passed to `CommandEncoder.beginRenderPass` (`GPURenderPassDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCommandEncoder/beginRenderPass
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    color_attachments: []const ?ColorAttachment,
    depth_stencil_attachment: ?DepthStencilAttachment = null,
    occlusion_query_set: ?QuerySet = null,
    timestamp_writes: ?TimestampWrites = null,
    max_draw_count: ?u64 = null,

    /// Converts this descriptor into a JS `GPURenderPassDescriptor` handle.
    pub fn toHandle(self: Descriptor) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        const arr = zjb.global("Array").new(.{});
        defer arr.release();
        for (self.color_attachments) |maybe_ca| {
            if (maybe_ca) |ca| {
                const ca_h = ca.toHandle();
                defer ca_h.release();
                arr.call("push", .{ca_h}, void);
            } else {
                arr.call("push", .{webapi.Handle.null}, void);
            }
        }
        obj.set("colorAttachments", arr);
        if (self.depth_stencil_attachment) |dsa| {
            const dsa_h = dsa.toHandle();
            defer dsa_h.release();
            obj.set("depthStencilAttachment", dsa_h);
        }
        if (self.occlusion_query_set) |oqs| {
            std.debug.assert(!oqs.isNull());
            obj.set("occlusionQuerySet", oqs.handle);
        }
        if (self.timestamp_writes) |tw| {
            const tw_h = tw.toHandle();
            defer tw_h.release();
            obj.set("timestampWrites", tw_h);
        }
        if (self.max_draw_count) |mdc| {
            types.setU64(obj, "maxDrawCount", mdc);
        }
        return obj;
    }
};
