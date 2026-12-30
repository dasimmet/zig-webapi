//! Type-safe wrapper for `GPURenderPipeline` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPURenderPipeline

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const BindGroupLayout = @import("BindGroupLayout.zig");
const PipelineLayout = @import("PipelineLayout.zig");
const ShaderModule = @import("ShaderModule.zig");
const types = @import("types.zig");

// Shortcuts on imports
const RenderPipeline = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": RenderPipeline = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `GPURenderPipeline` handle.
pub fn fromHandle(handle: webapi.Handle) RenderPipeline {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: RenderPipeline) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: RenderPipeline) void {
    self.handle.release();
}

/// Copies `pipeline.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderPipeline/label
pub fn label(self: RenderPipeline, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `pipeline.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderPipeline/label
pub fn setLabel(self: RenderPipeline, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

/// Returns the `BindGroupLayout` at `index` (`pipeline.getBindGroupLayout`).
/// Caller must `.release()` the returned `BindGroupLayout`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPURenderPipeline/getBindGroupLayout
pub fn getBindGroupLayout(self: RenderPipeline, index: u32) BindGroupLayout {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.call(
        "getBindGroupLayout",
        .{types.jsNum(index)},
        webapi.Handle,
    );
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return BindGroupLayout.fromHandle(h);
}

// Extra classes
/// Pipeline layout selection (`"auto"` or explicit `PipelineLayout`).
pub const Layout = union(enum) {
    auto,
    explicit: PipelineLayout,

    /// Sets `"layout"` on `obj`.
    pub fn applyTo(self: Layout, obj: webapi.Handle) void {
        std.debug.assert(!obj.isNull());
        switch (self) {
            .auto => obj.set("layout", zjb.constString("auto")),
            .explicit => |pl| {
                std.debug.assert(!pl.isNull());
                obj.set("layout", pl.handle);
            },
        }
    }
};

/// Single vertex attribute in a `VertexBufferLayout` (`GPUVertexAttribute`).
pub const VertexAttribute = struct {
    format: types.VertexFormat,
    offset: u64,
    shader_location: u32,

    /// Converts this attribute into a JS `GPUVertexAttribute` handle.
    pub fn toHandle(self: VertexAttribute) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        obj.set("format", webapi.constTagName(self.format));
        types.setU64(obj, "offset", self.offset);
        types.setU32(obj, "shaderLocation", self.shader_location);
        return obj;
    }
};

/// Layout of a single vertex buffer slot (`GPUVertexBufferLayout`).
pub const VertexBufferLayout = struct {
    array_stride: u64,
    step_mode: types.VertexStepMode = .vertex,
    attributes: []const VertexAttribute,

    /// Converts this layout into a JS `GPUVertexBufferLayout` handle.
    pub fn toHandle(self: VertexBufferLayout) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setU64(obj, "arrayStride", self.array_stride);
        obj.set("stepMode", webapi.constTagName(self.step_mode));
        const arr = zjb.global("Array").new(.{});
        defer arr.release();
        for (self.attributes) |attr| {
            const a_h = attr.toHandle();
            defer a_h.release();
            arr.call("push", .{a_h}, void);
        }
        obj.set("attributes", arr);
        return obj;
    }
};

/// Vertex stage configuration (`GPUVertexState`).
pub const VertexState = struct {
    module: ShaderModule,
    entry_point: ?[]const u8 = null,
    buffers: []const ?VertexBufferLayout = &.{},

    /// Converts this vertex state into a JS `GPUVertexState` handle.
    pub fn toHandle(self: VertexState) webapi.Handle {
        std.debug.assert(!self.module.isNull());
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        obj.set("module", self.module.handle);
        types.setOptStr(obj, "entryPoint", self.entry_point);
        if (self.buffers.len > 0) {
            const arr = zjb.global("Array").new(.{});
            defer arr.release();
            for (self.buffers) |maybe_buf| {
                if (maybe_buf) |buf_layout| {
                    const b_h = buf_layout.toHandle();
                    defer b_h.release();
                    arr.call("push", .{b_h}, void);
                } else {
                    arr.call("push", .{webapi.Handle.null}, void);
                }
            }
            obj.set("buffers", arr);
        }
        return obj;
    }
};

/// Render target color attachment format and blend state (`GPUColorTargetState`).
pub const ColorTargetState = struct {
    format: types.TextureFormat,
    blend: ?types.BlendState = null,
    write_mask: u32 = types.ColorWrite.ALL,

    /// Converts this target state into a JS `GPUColorTargetState` handle.
    pub fn toHandle(self: ColorTargetState) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        obj.set("format", webapi.constTagName(self.format));
        if (self.blend) |b| {
            const b_h = b.toHandle();
            defer b_h.release();
            obj.set("blend", b_h);
        }
        if (self.write_mask != types.ColorWrite.ALL) {
            types.setU32(obj, "writeMask", self.write_mask);
        }
        return obj;
    }
};

/// Fragment stage configuration (`GPUFragmentState`).
pub const FragmentState = struct {
    module: ShaderModule,
    entry_point: ?[]const u8 = null,
    targets: []const ?ColorTargetState,

    /// Converts this fragment state into a JS `GPUFragmentState` handle.
    pub fn toHandle(self: FragmentState) webapi.Handle {
        std.debug.assert(!self.module.isNull());
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        obj.set("module", self.module.handle);
        types.setOptStr(obj, "entryPoint", self.entry_point);
        const arr = zjb.global("Array").new(.{});
        defer arr.release();
        for (self.targets) |maybe_target| {
            if (maybe_target) |target| {
                const t_h = target.toHandle();
                defer t_h.release();
                arr.call("push", .{t_h}, void);
            } else {
                arr.call("push", .{webapi.Handle.null}, void);
            }
        }
        obj.set("targets", arr);
        return obj;
    }
};

/// Primitive assembly and rasterization state (`GPUPrimitiveState`).
pub const PrimitiveState = struct {
    topology: types.PrimitiveTopology = .@"triangle-list",
    strip_index_format: ?types.IndexFormat = null,
    front_face: types.FrontFace = .ccw,
    cull_mode: types.CullMode = .none,
    unclipped_depth: bool = false,

    /// Converts this state into a JS `GPUPrimitiveState` handle.
    pub fn toHandle(self: PrimitiveState) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        obj.set("topology", webapi.constTagName(self.topology));
        if (self.strip_index_format) |sif| {
            obj.set("stripIndexFormat", webapi.constTagName(sif));
        }
        obj.set("frontFace", webapi.constTagName(self.front_face));
        obj.set("cullMode", webapi.constTagName(self.cull_mode));
        if (self.unclipped_depth) {
            obj.set("unclippedDepth", true);
        }
        return obj;
    }
};

/// Stencil operations for a polygon face (`GPUStencilFaceState`).
pub const StencilFaceState = struct {
    compare: types.CompareFunction = .always,
    fail_op: types.StencilOperation = .keep,
    depth_fail_op: types.StencilOperation = .keep,
    pass_op: types.StencilOperation = .keep,

    /// Converts this state into a JS `GPUStencilFaceState` handle.
    pub fn toHandle(self: StencilFaceState) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        obj.set("compare", webapi.constTagName(self.compare));
        obj.set("failOp", webapi.constTagName(self.fail_op));
        obj.set("depthFailOp", webapi.constTagName(self.depth_fail_op));
        obj.set("passOp", webapi.constTagName(self.pass_op));
        return obj;
    }
};

/// Depth and stencil attachment test configuration (`GPUDepthStencilState`).
pub const DepthStencilState = struct {
    format: types.TextureFormat,
    depth_write_enabled: ?bool = null,
    depth_compare: ?types.CompareFunction = null,
    stencil_front: ?StencilFaceState = null,
    stencil_back: ?StencilFaceState = null,
    stencil_read_mask: u32 = 0xFFFFFFFF,
    stencil_write_mask: u32 = 0xFFFFFFFF,
    depth_bias: i32 = 0,
    depth_bias_slope_scale: f32 = 0.0,
    depth_bias_clamp: f32 = 0.0,

    /// Converts this state into a JS `GPUDepthStencilState` handle.
    pub fn toHandle(self: DepthStencilState) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        obj.set("format", webapi.constTagName(self.format));
        if (self.depth_write_enabled) |dwe| {
            obj.set("depthWriteEnabled", dwe);
        }
        if (self.depth_compare) |dc| {
            obj.set("depthCompare", webapi.constTagName(dc));
        }
        if (self.stencil_front) |sf| {
            const sf_h = sf.toHandle();
            defer sf_h.release();
            obj.set("stencilFront", sf_h);
        }
        if (self.stencil_back) |sb| {
            const sb_h = sb.toHandle();
            defer sb_h.release();
            obj.set("stencilBack", sb_h);
        }
        if (self.stencil_read_mask != 0xFFFFFFFF) {
            types.setU32(obj, "stencilReadMask", self.stencil_read_mask);
        }
        if (self.stencil_write_mask != 0xFFFFFFFF) {
            types.setU32(obj, "stencilWriteMask", self.stencil_write_mask);
        }
        if (self.depth_bias != 0) obj.set("depthBias", self.depth_bias);
        if (self.depth_bias_slope_scale != 0.0) {
            obj.set("depthBiasSlopeScale", self.depth_bias_slope_scale);
        }
        if (self.depth_bias_clamp != 0.0) {
            obj.set("depthBiasClamp", self.depth_bias_clamp);
        }
        return obj;
    }
};

/// Multisample anti-aliasing configuration (`GPUMultisampleState`).
pub const MultisampleState = struct {
    count: u32 = 1,
    mask: u32 = 0xFFFFFFFF,
    alpha_to_coverage_enabled: bool = false,

    /// Converts this state into a JS `GPUMultisampleState` handle.
    pub fn toHandle(self: MultisampleState) webapi.Handle {
        std.debug.assert(self.count >= 1);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        types.setU32(obj, "count", self.count);
        types.setU32(obj, "mask", self.mask);
        if (self.alpha_to_coverage_enabled) {
            obj.set("alphaToCoverageEnabled", true);
        }
        return obj;
    }
};

/// Render pipeline descriptor (`GPURenderPipelineDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createRenderPipeline
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    layout: Layout = .auto,
    vertex: VertexState,
    primitive: ?PrimitiveState = null,
    depth_stencil: ?DepthStencilState = null,
    multisample: ?MultisampleState = null,
    fragment: ?FragmentState = null,

    /// Converts this descriptor into a JS `GPURenderPipelineDescriptor` handle.
    pub fn toHandle(self: Descriptor) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        self.layout.applyTo(obj);
        const vert_h = self.vertex.toHandle();
        defer vert_h.release();
        obj.set("vertex", vert_h);
        if (self.primitive) |p| {
            const p_h = p.toHandle();
            defer p_h.release();
            obj.set("primitive", p_h);
        }
        if (self.depth_stencil) |ds| {
            const ds_h = ds.toHandle();
            defer ds_h.release();
            obj.set("depthStencil", ds_h);
        }
        if (self.multisample) |ms| {
            const ms_h = ms.toHandle();
            defer ms_h.release();
            obj.set("multisample", ms_h);
        }
        if (self.fragment) |frag| {
            const frag_h = frag.toHandle();
            defer frag_h.release();
            obj.set("fragment", frag_h);
        }
        return obj;
    }
};
