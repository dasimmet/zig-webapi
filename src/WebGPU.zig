//! Type-safe wrapper for the browser WebGPU API (`navigator.gpu` / `GPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/WebGPU_API
//!
//! Covers adapter discovery (`fromNavigator`, `requestAdapter`), logical
//! devices (`Adapter.requestDevice`), canvas swap-chain configuration
//! (`CanvasContext`), GPU buffers, textures, samplers, WGSL shader modules,
//! bind groups, render/compute pipelines, command encoders, render bundles, and
//! queue submission.

// 1. Imports
const std = @import("std");
const webapi = @import("webapi.zig");
const types = @import("WebGPU/types.zig");

pub const Adapter = @import("WebGPU/Adapter.zig");
pub const BindGroup = @import("WebGPU/BindGroup.zig");
pub const BindGroupLayout = @import("WebGPU/BindGroupLayout.zig");
pub const Buffer = @import("WebGPU/Buffer.zig");
pub const CanvasContext = @import("WebGPU/CanvasContext.zig");
pub const CommandBuffer = @import("WebGPU/CommandBuffer.zig");
pub const CommandEncoder = @import("WebGPU/CommandEncoder.zig");
pub const ComputePassEncoder = @import("WebGPU/ComputePassEncoder.zig");
pub const ComputePipeline = @import("WebGPU/ComputePipeline.zig");
pub const Device = @import("WebGPU/Device.zig");
pub const PipelineLayout = @import("WebGPU/PipelineLayout.zig");
pub const QuerySet = @import("WebGPU/QuerySet.zig");
pub const Queue = @import("WebGPU/Queue.zig");
pub const RenderBundle = @import("WebGPU/RenderBundle.zig");
pub const RenderBundleEncoder = @import("WebGPU/RenderBundleEncoder.zig");
pub const RenderPassEncoder = @import("WebGPU/RenderPassEncoder.zig");
pub const RenderPipeline = @import("WebGPU/RenderPipeline.zig");
pub const Sampler = @import("WebGPU/Sampler.zig");
pub const ShaderModule = @import("WebGPU/ShaderModule.zig");
pub const Texture = @import("WebGPU/Texture.zig");
pub const TextureView = @import("WebGPU/TextureView.zig");

// 2. Shortcuts on imports
const WebGPU = @This();
const Promise = webapi.Promise;
const zjb = webapi.zjb;

pub const AdapterInfo = Adapter.AdapterInfo;
pub const DeviceDescriptor = Adapter.DeviceDescriptor;
pub const SupportedFeatures = Adapter.SupportedFeatures;
pub const SupportedLimits = Adapter.SupportedLimits;
pub const Error = Device.Error;
pub const DeviceLostInfo = Device.DeviceLostInfo;
pub const CompilationInfo = ShaderModule.CompilationInfo;
pub const CompilationMessage = ShaderModule.CompilationMessage;

pub const BufferUsage = types.BufferUsage;
pub const TextureUsage = types.TextureUsage;
pub const ShaderStage = types.ShaderStage;
pub const MapMode = types.MapMode;
pub const ColorWrite = types.ColorWrite;

pub const PowerPreference = types.PowerPreference;
pub const CanvasAlphaMode = types.CanvasAlphaMode;
pub const TextureFormat = types.TextureFormat;
pub const TextureDimension = types.TextureDimension;
pub const TextureViewDimension = types.TextureViewDimension;
pub const TextureAspect = types.TextureAspect;
pub const BufferMapState = types.BufferMapState;
pub const PrimitiveTopology = types.PrimitiveTopology;
pub const FrontFace = types.FrontFace;
pub const CullMode = types.CullMode;
pub const IndexFormat = types.IndexFormat;
pub const VertexFormat = types.VertexFormat;
pub const VertexStepMode = types.VertexStepMode;
pub const CompareFunction = types.CompareFunction;
pub const StencilOperation = types.StencilOperation;
pub const BlendFactor = types.BlendFactor;
pub const BlendOperation = types.BlendOperation;
pub const LoadOp = types.LoadOp;
pub const StoreOp = types.StoreOp;
pub const AddressMode = types.AddressMode;
pub const FilterMode = types.FilterMode;
pub const MipmapFilterMode = types.MipmapFilterMode;
pub const BufferBindingType = types.BufferBindingType;
pub const SamplerBindingType = types.SamplerBindingType;
pub const TextureSampleType = types.TextureSampleType;
pub const StorageTextureAccess = types.StorageTextureAccess;
pub const ErrorFilter = types.ErrorFilter;
pub const DeviceLostReason = types.DeviceLostReason;
pub const CompilationMessageType = types.CompilationMessageType;
pub const QueryType = types.QueryType;

pub const Color = types.Color;
pub const Extent3D = types.Extent3D;
pub const Origin3D = types.Origin3D;
pub const Origin2D = types.Origin2D;
pub const BlendComponent = types.BlendComponent;
pub const BlendState = types.BlendState;
pub const TexelCopyBufferLayout = types.TexelCopyBufferLayout;
pub const TexelCopyBufferInfo = types.TexelCopyBufferInfo;
pub const TexelCopyTextureInfo = types.TexelCopyTextureInfo;
pub const CopyExternalImageSourceInfo = types.CopyExternalImageSourceInfo;
pub const CopyExternalImageDestInfo = types.CopyExternalImageDestInfo;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": WebGPU = .{ .handle = .null };

// 7. Public functions
/// Returns `true` if `navigator.gpu` is available in the current environment
/// (requires a secure context and browser WebGPU support).
/// https://developer.mozilla.org/en-US/docs/Web/API/Navigator/gpu
pub fn isSupported() bool {
    const nav = zjb.global("navigator");
    const h = nav.get("gpu", zjb.Handle);
    defer h.release();
    return !h.isNull();
}

/// Acquires an owned `WebGPU` (`GPU`) handle from `navigator.gpu`, or `.null`
/// if WebGPU is not supported. Caller must `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/Navigator/gpu
pub fn fromNavigator() WebGPU {
    const h = zjb.global("navigator").get("gpu", zjb.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return fromHandle(h);
}

/// Wraps a non-null JS `GPU` handle.
pub fn fromHandle(handle: zjb.Handle) WebGPU {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: WebGPU) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: WebGPU) void {
    self.handle.release();
}

/// Requests a physical GPU `Adapter` (`gpu.requestAdapter`).
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPU/requestAdapter
pub fn requestAdapter(
    self: WebGPU,
    options: ?RequestAdapterOptions,
) Promise.Typed(?Adapter) {
    std.debug.assert(!self.handle.isNull());
    const p = if (options) |opt| blk: {
        const opt_h = opt.toHandle();
        defer opt_h.release();
        break :blk self.handle.call("requestAdapter", .{opt_h}, zjb.Handle);
    } else self.handle.call("requestAdapter", .{}, zjb.Handle);
    if (p.isNull()) {
        p.release();
        return .{ .promise = .null };
    }
    return .fromHandle(p);
}

/// Returns the browser's optimal `TextureFormat` for swap-chain canvases
/// (`gpu.getPreferredCanvasFormat`), or `null` if unrecognized.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPU/getPreferredCanvasFormat
pub fn getPreferredCanvasFormat(self: WebGPU) ?TextureFormat {
    std.debug.assert(!self.handle.isNull());
    var buf: [48]u8 = undefined;
    const raw = self.getPreferredCanvasFormatRaw(&buf);
    return std.meta.stringToEnum(TextureFormat, raw);
}

/// Copies the string returned by `gpu.getPreferredCanvasFormat()` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPU/getPreferredCanvasFormat
pub fn getPreferredCanvasFormatRaw(self: WebGPU, buf: []u8) []u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(buf.len > 0);
    const fmt_h = self.handle.call("getPreferredCanvasFormat", .{}, zjb.Handle);
    defer fmt_h.release();
    if (fmt_h.isNull()) return "";
    return webapi.String.readHandle(fmt_h, buf);
}

/// Returns the `SupportedFeatures` set of supported WGSL language extensions
/// (`gpu.wgslLanguageFeatures`). Caller must `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPU/wgslLanguageFeatures
pub fn wgslLanguageFeatures(self: WebGPU) SupportedFeatures {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.get("wgslLanguageFeatures", zjb.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return SupportedFeatures.fromHandle(h);
}

// 8. Extra classes
/// Options passed to `WebGPU.requestAdapter` (`GPURequestAdapterOptions`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPU/requestAdapter
pub const RequestAdapterOptions = struct {
    power_preference: ?PowerPreference = null,
    force_fallback_adapter: bool = false,
    feature_level: ?[]const u8 = null,

    /// Converts these options into a JS `GPURequestAdapterOptions` handle.
    pub fn toHandle(self: RequestAdapterOptions) zjb.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        if (self.power_preference) |pp| {
            obj.set("powerPreference", webapi.constTagName(pp));
        }
        if (self.force_fallback_adapter) {
            obj.set("forceFallbackAdapter", true);
        }
        types.setOptStr(obj, "featureLevel", self.feature_level);
        return obj;
    }
};
