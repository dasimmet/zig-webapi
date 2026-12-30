//! Shared WebGPU WebIDL enums, bitmask constants, value descriptors, and
//! JS-interop helpers.
//! https://developer.mozilla.org/en-US/docs/Web/API/WebGPU_API

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");

// Shortcuts on imports
const zjb = webapi.zjb;

// Extra classes and constants
/// Bitmask flags for `GPUBufferDescriptor.usage`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer/usage
pub const BufferUsage = struct {
    /// Buffer can be mapped for reading (`GPUBufferUsage.MAP_READ`).
    pub const MAP_READ: u32 = 0x0001;
    /// Buffer can be mapped for writing (`GPUBufferUsage.MAP_WRITE`).
    pub const MAP_WRITE: u32 = 0x0002;
    /// Buffer can be used as a copy/resolve source (`GPUBufferUsage.COPY_SRC`).
    pub const COPY_SRC: u32 = 0x0004;
    /// Buffer can be used as a copy/write destination (`GPUBufferUsage.COPY_DST`).
    pub const COPY_DST: u32 = 0x0008;
    /// Buffer can be bound as an index buffer (`GPUBufferUsage.INDEX`).
    pub const INDEX: u32 = 0x0010;
    /// Buffer can be bound as a vertex buffer (`GPUBufferUsage.VERTEX`).
    pub const VERTEX: u32 = 0x0020;
    /// Buffer can be bound as a uniform buffer (`GPUBufferUsage.UNIFORM`).
    pub const UNIFORM: u32 = 0x0040;
    /// Buffer can be bound as a storage buffer (`GPUBufferUsage.STORAGE`).
    pub const STORAGE: u32 = 0x0080;
    /// Buffer can hold indirect draw/dispatch args (`GPUBufferUsage.INDIRECT`).
    pub const INDIRECT: u32 = 0x0100;
    /// Buffer can receive query resolve results (`GPUBufferUsage.QUERY_RESOLVE`).
    pub const QUERY_RESOLVE: u32 = 0x0200;
};

/// Bitmask flags for `GPUTextureDescriptor.usage`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/usage
pub const TextureUsage = struct {
    /// Texture can be used as a copy source (`GPUTextureUsage.COPY_SRC`).
    pub const COPY_SRC: u32 = 0x01;
    /// Texture can be used as a copy/write destination (`GPUTextureUsage.COPY_DST`).
    pub const COPY_DST: u32 = 0x02;
    /// Texture can be sampled in a shader (`GPUTextureUsage.TEXTURE_BINDING`).
    pub const TEXTURE_BINDING: u32 = 0x04;
    /// Texture can be bound as storage (`GPUTextureUsage.STORAGE_BINDING`).
    pub const STORAGE_BINDING: u32 = 0x08;
    /// Texture can be used as a render pass attachment (`GPUTextureUsage.RENDER_ATTACHMENT`).
    pub const RENDER_ATTACHMENT: u32 = 0x10;
};

/// Bitmask flags for `GPUBindGroupLayoutEntry.visibility`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createBindGroupLayout
pub const ShaderStage = struct {
    /// Visible to vertex shader stages (`GPUShaderStage.VERTEX`).
    pub const VERTEX: u32 = 0x1;
    /// Visible to fragment shader stages (`GPUShaderStage.FRAGMENT`).
    pub const FRAGMENT: u32 = 0x2;
    /// Visible to compute shader stages (`GPUShaderStage.COMPUTE`).
    pub const COMPUTE: u32 = 0x4;
};

/// Bitmask flags for `GPUBuffer.mapAsync`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer/mapAsync
pub const MapMode = struct {
    /// Map buffer for CPU reading (`GPUMapMode.READ`).
    pub const READ: u32 = 0x0001;
    /// Map buffer for CPU writing (`GPUMapMode.WRITE`).
    pub const WRITE: u32 = 0x0002;
};

/// Bitmask flags for `GPUColorTargetState.writeMask`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createRenderPipeline
pub const ColorWrite = struct {
    /// Enable red channel writes (`GPUColorWrite.RED`).
    pub const RED: u32 = 0x1;
    /// Enable green channel writes (`GPUColorWrite.GREEN`).
    pub const GREEN: u32 = 0x2;
    /// Enable blue channel writes (`GPUColorWrite.BLUE`).
    pub const BLUE: u32 = 0x4;
    /// Enable alpha channel writes (`GPUColorWrite.ALPHA`).
    pub const ALPHA: u32 = 0x8;
    /// Enable all RGBA channel writes (`GPUColorWrite.ALL`).
    pub const ALL: u32 = 0xF;
};

/// Adapter power preference hint passed to `GPU.requestAdapter`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPU/requestAdapter
pub const PowerPreference = enum {
    @"low-power",
    @"high-performance",
};

/// Alpha compositing mode for `GPUCanvasContext.configure`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCanvasContext/configure
pub const CanvasAlphaMode = enum {
    @"opaque",
    premultiplied,
};

/// Core WebGPU texture formats (`GPUTextureFormat`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUTexture/format
pub const TextureFormat = enum {
    r8unorm,
    r8snorm,
    r8uint,
    r8sint,
    r16uint,
    r16sint,
    r16float,
    rg8unorm,
    rg8snorm,
    rg8uint,
    rg8sint,
    r32uint,
    r32sint,
    r32float,
    rg16uint,
    rg16sint,
    rg16float,
    rgba8unorm,
    @"rgba8unorm-srgb",
    rgba8snorm,
    rgba8uint,
    rgba8sint,
    bgra8unorm,
    @"bgra8unorm-srgb",
    rgb9e5ufloat,
    rgb10a2uint,
    rgb10a2unorm,
    rg11b10ufloat,
    rg32uint,
    rg32sint,
    rg32float,
    rgba16uint,
    rgba16sint,
    rgba16float,
    rgba32uint,
    rgba32sint,
    rgba32float,
    stencil8,
    depth16unorm,
    depth24plus,
    @"depth24plus-stencil8",
    depth32float,
    @"depth32float-stencil8",
};

/// Dimensionality of a `GPUTexture` (`GPUTextureDimension`).
pub const TextureDimension = enum {
    @"1d",
    @"2d",
    @"3d",
};

/// Dimensionality of a `GPUTextureView` (`GPUTextureViewDimension`).
pub const TextureViewDimension = enum {
    @"1d",
    @"2d",
    @"2d-array",
    cube,
    @"cube-array",
    @"3d",
};

/// Aspect of a texture selected by a view or copy (`GPUTextureAspect`).
pub const TextureAspect = enum {
    all,
    @"stencil-only",
    @"depth-only",
};

/// Mapping state of a `GPUBuffer` (`GPUBufferMapState`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer/mapState
pub const BufferMapState = enum {
    unmapped,
    pending,
    mapped,
};

/// Primitive topology for render pipelines (`GPUPrimitiveTopology`).
pub const PrimitiveTopology = enum {
    @"point-list",
    @"line-list",
    @"line-strip",
    @"triangle-list",
    @"triangle-strip",
};

/// Front-facing triangle winding order (`GPUFrontFace`).
pub const FrontFace = enum {
    ccw,
    cw,
};

/// Face culling mode (`GPUCullMode`).
pub const CullMode = enum {
    none,
    front,
    back,
};

/// Index buffer element format (`GPUIndexFormat`).
pub const IndexFormat = enum {
    uint16,
    uint32,
};

/// Vertex attribute format (`GPUVertexFormat`).
pub const VertexFormat = enum {
    uint8x2,
    uint8x4,
    sint8x2,
    sint8x4,
    unorm8x2,
    unorm8x4,
    snorm8x2,
    snorm8x4,
    uint16x2,
    uint16x4,
    sint16x2,
    sint16x4,
    unorm16x2,
    unorm16x4,
    snorm16x2,
    snorm16x4,
    float16x2,
    float16x4,
    float32,
    float32x2,
    float32x3,
    float32x4,
    uint32,
    uint32x2,
    uint32x3,
    uint32x4,
    sint32,
    sint32x2,
    sint32x3,
    sint32x4,
    @"unorm10-10-10-2",
};

/// Vertex buffer step mode (`GPUVertexStepMode`).
pub const VertexStepMode = enum {
    vertex,
    instance,
};

/// Comparison function for depth, stencil, and comparison samplers.
pub const CompareFunction = enum {
    never,
    less,
    equal,
    @"less-equal",
    greater,
    @"not-equal",
    @"greater-equal",
    always,
};

/// Stencil buffer update operation (`GPUStencilOperation`).
pub const StencilOperation = enum {
    keep,
    zero,
    replace,
    invert,
    @"increment-clamp",
    @"decrement-clamp",
    @"increment-wrap",
    @"decrement-wrap",
};

/// Blend factor (`GPUBlendFactor`).
pub const BlendFactor = enum {
    zero,
    one,
    src,
    @"one-minus-src",
    @"src-alpha",
    @"one-minus-src-alpha",
    dst,
    @"one-minus-dst",
    @"dst-alpha",
    @"one-minus-dst-alpha",
    @"src-alpha-saturated",
    constant,
    @"one-minus-constant",
};

/// Blend operation (`GPUBlendOperation`).
pub const BlendOperation = enum {
    add,
    subtract,
    @"reverse-subtract",
    min,
    max,
};

/// Render pass attachment load operation (`GPULoadOp`).
pub const LoadOp = enum {
    load,
    clear,
};

/// Render pass attachment store operation (`GPUStoreOp`).
pub const StoreOp = enum {
    store,
    discard,
};

/// Texture sampler coordinate address mode (`GPUAddressMode`).
pub const AddressMode = enum {
    @"clamp-to-edge",
    repeat,
    @"mirror-repeat",
};

/// Texture sampler filtering mode (`GPUFilterMode`).
pub const FilterMode = enum {
    nearest,
    linear,
};

/// Texture sampler mipmap filtering mode (`GPUMipmapFilterMode`).
pub const MipmapFilterMode = enum {
    nearest,
    linear,
};

/// Buffer binding type in a `BindGroupLayout` (`GPUBufferBindingType`).
pub const BufferBindingType = enum {
    uniform,
    storage,
    @"read-only-storage",
};

/// Sampler binding type in a `BindGroupLayout` (`GPUSamplerBindingType`).
pub const SamplerBindingType = enum {
    filtering,
    @"non-filtering",
    comparison,
};

/// Texture sample type in a `BindGroupLayout` (`GPUTextureSampleType`).
pub const TextureSampleType = enum {
    float,
    @"unfilterable-float",
    depth,
    sint,
    uint,
};

/// Storage texture access mode (`GPUStorageTextureAccess`).
pub const StorageTextureAccess = enum {
    @"write-only",
    @"read-only",
    @"read-write",
};

/// Error scope filter passed to `Device.pushErrorScope` (`GPUErrorFilter`).
pub const ErrorFilter = enum {
    validation,
    @"out-of-memory",
    internal,
};

/// Reason reported by `DeviceLostInfo.reason` (`GPUDeviceLostReason`).
pub const DeviceLostReason = enum {
    unknown,
    destroyed,
};

/// Severity of a WGSL `CompilationMessage` (`GPUCompilationMessageType`).
pub const CompilationMessageType = enum {
    @"error",
    warning,
    info,
};

/// Query type for `QuerySet` (`GPUQueryType`).
pub const QueryType = enum {
    occlusion,
    timestamp,
};

/// RGBA color value (`GPUColorDict`).
pub const Color = struct {
    r: f64 = 0.0,
    g: f64 = 0.0,
    b: f64 = 0.0,
    a: f64 = 1.0,

    /// Converts this `Color` into a JS `GPUColorDict` object handle.
    pub fn toHandle(self: Color) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        obj.set("r", self.r);
        obj.set("g", self.g);
        obj.set("b", self.b);
        obj.set("a", self.a);
        return obj;
    }
};

/// Three-dimensional texture or copy extent (`GPUExtent3DDict`).
pub const Extent3D = struct {
    width: u32,
    height: u32 = 1,
    depth_or_array_layers: u32 = 1,

    /// Converts this `Extent3D` into a JS `GPUExtent3DDict` object handle.
    pub fn toHandle(self: Extent3D) webapi.Handle {
        std.debug.assert(self.width > 0);
        std.debug.assert(self.height > 0);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        setU32(obj, "width", self.width);
        setU32(obj, "height", self.height);
        setU32(obj, "depthOrArrayLayers", self.depth_or_array_layers);
        return obj;
    }
};

/// Three-dimensional origin offset (`GPUOrigin3DDict`).
pub const Origin3D = struct {
    x: u32 = 0,
    y: u32 = 0,
    z: u32 = 0,

    /// Converts this `Origin3D` into a JS `GPUOrigin3DDict` object handle.
    pub fn toHandle(self: Origin3D) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        setU32(obj, "x", self.x);
        setU32(obj, "y", self.y);
        setU32(obj, "z", self.z);
        return obj;
    }
};

/// Two-dimensional origin offset (`GPUOrigin2DDict`).
pub const Origin2D = struct {
    x: u32 = 0,
    y: u32 = 0,

    /// Converts this `Origin2D` into a JS `GPUOrigin2DDict` object handle.
    pub fn toHandle(self: Origin2D) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        setU32(obj, "x", self.x);
        setU32(obj, "y", self.y);
        return obj;
    }
};

/// Single color or alpha blend component (`GPUBlendComponent`).
pub const BlendComponent = struct {
    operation: BlendOperation = .add,
    src_factor: BlendFactor = .one,
    dst_factor: BlendFactor = .zero,

    /// Converts this `BlendComponent` into a JS object handle.
    pub fn toHandle(self: BlendComponent) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        obj.set("operation", webapi.constTagName(self.operation));
        obj.set("srcFactor", webapi.constTagName(self.src_factor));
        obj.set("dstFactor", webapi.constTagName(self.dst_factor));
        return obj;
    }
};

/// Color and alpha blend state (`GPUBlendState`).
pub const BlendState = struct {
    color: BlendComponent = .{},
    alpha: BlendComponent = .{},

    /// Converts this `BlendState` into a JS object handle.
    pub fn toHandle(self: BlendState) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        const color_h = self.color.toHandle();
        defer color_h.release();
        obj.set("color", color_h);
        const alpha_h = self.alpha.toHandle();
        defer alpha_h.release();
        obj.set("alpha", alpha_h);
        return obj;
    }
};

/// Layout of texel data in linear memory (`GPUTexelCopyBufferLayout`).
pub const TexelCopyBufferLayout = struct {
    offset: u64 = 0,
    bytes_per_row: ?u32 = null,
    rows_per_image: ?u32 = null,

    /// Converts this layout into a JS `GPUTexelCopyBufferLayout` object handle.
    pub fn toHandle(self: TexelCopyBufferLayout) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        setU64(obj, "offset", self.offset);
        if (self.bytes_per_row) |bpr| setU32(obj, "bytesPerRow", bpr);
        if (self.rows_per_image) |rpi| setU32(obj, "rowsPerImage", rpi);
        return obj;
    }
};

/// Buffer source or destination for texel copy commands (`GPUTexelCopyBufferInfo`).
pub const TexelCopyBufferInfo = struct {
    buffer: webapi.Handle,
    offset: u64 = 0,
    bytes_per_row: ?u32 = null,
    rows_per_image: ?u32 = null,

    /// Converts this descriptor into a JS `GPUTexelCopyBufferInfo` object handle.
    pub fn toHandle(self: TexelCopyBufferInfo) webapi.Handle {
        std.debug.assert(!self.buffer.isNull());
        std.debug.assert(@backingInt(self.buffer) != 0);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        obj.set("buffer", self.buffer);
        setU64(obj, "offset", self.offset);
        if (self.bytes_per_row) |bpr| setU32(obj, "bytesPerRow", bpr);
        if (self.rows_per_image) |rpi| setU32(obj, "rowsPerImage", rpi);
        return obj;
    }
};

/// Texture source or destination for texel copy commands
/// (`GPUTexelCopyTextureInfo`).
pub const TexelCopyTextureInfo = struct {
    texture: webapi.Handle,
    mip_level: u32 = 0,
    origin: ?Origin3D = null,
    aspect: ?TextureAspect = null,

    /// Converts this descriptor into a JS `GPUTexelCopyTextureInfo` object handle.
    pub fn toHandle(self: TexelCopyTextureInfo) webapi.Handle {
        std.debug.assert(!self.texture.isNull());
        std.debug.assert(@backingInt(self.texture) != 0);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        obj.set("texture", self.texture);
        setU32(obj, "mipLevel", self.mip_level);
        if (self.origin) |orig| {
            const orig_h = orig.toHandle();
            defer orig_h.release();
            obj.set("origin", orig_h);
        }
        if (self.aspect) |asp| {
            obj.set("aspect", webapi.constTagName(asp));
        }
        return obj;
    }
};

/// External image source descriptor (`GPUCopyExternalImageSourceInfo`).
pub const CopyExternalImageSourceInfo = struct {
    source: webapi.Handle,
    origin: ?Origin2D = null,
    flip_y: bool = false,

    /// Converts this descriptor into a JS `GPUCopyExternalImageSourceInfo` handle.
    pub fn toHandle(self: CopyExternalImageSourceInfo) webapi.Handle {
        std.debug.assert(!self.source.isNull());
        std.debug.assert(@backingInt(self.source) != 0);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        obj.set("source", self.source);
        if (self.origin) |orig| {
            const orig_h = orig.toHandle();
            defer orig_h.release();
            obj.set("origin", orig_h);
        }
        if (self.flip_y) {
            obj.set("flipY", true);
        }
        return obj;
    }
};

/// External image copy destination (`GPUCopyExternalImageDestInfo`).
pub const CopyExternalImageDestInfo = struct {
    texture: webapi.Handle,
    mip_level: u32 = 0,
    origin: ?Origin3D = null,
    aspect: ?TextureAspect = null,
    premultiplied_alpha: bool = false,

    /// Converts this descriptor into a JS `GPUCopyExternalImageDestInfo` handle.
    pub fn toHandle(self: CopyExternalImageDestInfo) webapi.Handle {
        std.debug.assert(!self.texture.isNull());
        std.debug.assert(@backingInt(self.texture) != 0);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        obj.set("texture", self.texture);
        setU32(obj, "mipLevel", self.mip_level);
        if (self.origin) |orig| {
            const orig_h = orig.toHandle();
            defer orig_h.release();
            obj.set("origin", orig_h);
        }
        if (self.aspect) |asp| {
            obj.set("aspect", webapi.constTagName(asp));
        }
        if (self.premultiplied_alpha) {
            obj.set("premultipliedAlpha", true);
        }
        return obj;
    }
};

// Public internal-interop helpers (shared across src/WebGPU/)
/// Converts an unsigned Zig integer to `f64` for JS WebIDL number arguments.
pub fn jsNum(v: anytype) f64 {
    std.debug.assert(v >= 0);
    return @as(f64, @floatFromInt(v));
}

/// Sets a `[]const u8` property on a JS object and releases the temporary
/// string handle.
pub fn setStr(
    obj: webapi.Handle,
    comptime field: []const u8,
    val: []const u8,
) void {
    std.debug.assert(!obj.isNull());
    std.debug.assert(field.len > 0);
    const s = zjb.string(val);
    defer s.release();
    obj.set(field, s);
}

/// Sets an optional `[]const u8` property on a JS object when non-null.
pub fn setOptStr(
    obj: webapi.Handle,
    comptime field: []const u8,
    val: ?[]const u8,
) void {
    std.debug.assert(!obj.isNull());
    std.debug.assert(field.len > 0);
    if (val) |v| setStr(obj, field, v);
}

/// Sets a `u32` property on a JS object as a JS number (`f64`).
pub fn setU32(obj: webapi.Handle, comptime field: []const u8, val: u32) void {
    std.debug.assert(!obj.isNull());
    std.debug.assert(field.len > 0);
    obj.set(field, @as(f64, @floatFromInt(val)));
}

/// Sets a `u64` property on a JS object as a JS number (`f64`).
pub fn setU64(obj: webapi.Handle, comptime field: []const u8, val: u64) void {
    std.debug.assert(!obj.isNull());
    std.debug.assert(field.len > 0);
    obj.set(field, @as(f64, @floatFromInt(val)));
}

/// Reads a JS string property from `h` into `buf`.
pub fn readStringProp(
    h: webapi.Handle,
    comptime prop: []const u8,
    buf: []u8,
) []u8 {
    std.debug.assert(!h.isNull());
    std.debug.assert(buf.len > 0);
    const val_h = h.get(prop, webapi.Handle);
    defer val_h.release();
    if (val_h.isNull()) return "";
    return webapi.String.readHandle(val_h, buf);
}

/// Reads a JS numeric property as `u32`, clamping non-positive values to 0.
pub fn readU32Prop(h: webapi.Handle, comptime prop: []const u8) u32 {
    std.debug.assert(!h.isNull());
    std.debug.assert(@backingInt(h) != 0);
    const raw = h.get(prop, f64);
    return if (raw > 0.0) @intFromFloat(raw) else 0;
}

/// Reads a JS numeric property as `u64`, clamping non-positive values to 0.
pub fn readU64Prop(h: webapi.Handle, comptime prop: []const u8) u64 {
    std.debug.assert(!h.isNull());
    std.debug.assert(@backingInt(h) != 0);
    const raw = h.get(prop, f64);
    return if (raw > 0.0) @intFromFloat(raw) else 0;
}

/// Creates a temporary JS `Uint32Array` view over `values`. Caller must
/// `.release()` the returned handle.
pub fn u32ArrayView(values: []const u32) webapi.Handle {
    std.debug.assert(values.len > 0);
    const dv = zjb.dataView(values);
    defer dv.release();
    const buf_h = dv.get("buffer", webapi.Handle);
    defer buf_h.release();
    const byte_offset = dv.get("byteOffset", i32);
    const arr = zjb.global("Uint32Array").new(.{
        buf_h,
        byte_offset,
        @as(f64, @floatFromInt(values.len)),
    });
    std.debug.assert(!arr.isNull());
    return arr;
}
