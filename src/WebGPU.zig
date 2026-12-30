//! Type-safe wrapper for the browser WebGPU API (`navigator.gpu` / `GPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/WebGPU_API
//!
//! Covers adapter discovery (`fromNavigator`, `requestAdapter`), logical
//! devices (`Adapter.requestDevice`), canvas swap-chain configuration
//! (`CanvasContext`), GPU buffers, textures, samplers, WGSL shader modules,
//! bind groups, render/compute pipelines, command encoders, render bundles, and
//! queue submission.

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");
const types = @import("WebGPU/types.zig");

/// Physical/virtual GPU `GPUAdapter` wrapper.
pub const Adapter = @import("WebGPU/Adapter.zig");
/// Resource `GPUBindGroup` wrapper.
pub const BindGroup = @import("WebGPU/BindGroup.zig");
/// Resource layout `GPUBindGroupLayout` wrapper.
pub const BindGroupLayout = @import("WebGPU/BindGroupLayout.zig");
/// Device-memory `GPUBuffer` wrapper.
pub const Buffer = @import("WebGPU/Buffer.zig");
/// Swap-chain `GPUCanvasContext` wrapper.
pub const CanvasContext = @import("WebGPU/CanvasContext.zig");
/// Recorded `GPUCommandBuffer` wrapper.
pub const CommandBuffer = @import("WebGPU/CommandBuffer.zig");
/// Command-recording `GPUCommandEncoder` wrapper.
pub const CommandEncoder = @import("WebGPU/CommandEncoder.zig");
/// Compute pass `GPUComputePassEncoder` wrapper.
pub const ComputePassEncoder = @import("WebGPU/ComputePassEncoder.zig");
/// Compiled `GPUComputePipeline` wrapper.
pub const ComputePipeline = @import("WebGPU/ComputePipeline.zig");
/// Logical `GPUDevice` wrapper.
pub const Device = @import("WebGPU/Device.zig");
/// Explicit `GPUPipelineLayout` wrapper.
pub const PipelineLayout = @import("WebGPU/PipelineLayout.zig");
/// Occlusion/timestamp `GPUQuerySet` wrapper.
pub const QuerySet = @import("WebGPU/QuerySet.zig");
/// Command submission `GPUQueue` wrapper.
pub const Queue = @import("WebGPU/Queue.zig");
/// Pre-recorded `GPURenderBundle` wrapper.
pub const RenderBundle = @import("WebGPU/RenderBundle.zig");
/// Bundle-recording `GPURenderBundleEncoder` wrapper.
pub const RenderBundleEncoder = @import("WebGPU/RenderBundleEncoder.zig");
/// Render pass `GPURenderPassEncoder` wrapper.
pub const RenderPassEncoder = @import("WebGPU/RenderPassEncoder.zig");
/// Compiled `GPURenderPipeline` wrapper.
pub const RenderPipeline = @import("WebGPU/RenderPipeline.zig");
/// Texture filtering `GPUSampler` wrapper.
pub const Sampler = @import("WebGPU/Sampler.zig");
/// WGSL `GPUShaderModule` wrapper.
pub const ShaderModule = @import("WebGPU/ShaderModule.zig");
/// Multi-dimensional `GPUTexture` wrapper.
pub const Texture = @import("WebGPU/Texture.zig");
/// Sampled/attachment `GPUTextureView` wrapper.
pub const TextureView = @import("WebGPU/TextureView.zig");

// Shortcuts on imports
const WebGPU = @This();
const Promise = webapi.Promise;
const zjb = webapi.zjb;

/// Re-exported `GPUAdapterInfo` wrapper.
pub const AdapterInfo = Adapter.AdapterInfo;
/// Re-exported `GPUDeviceDescriptor` struct.
pub const DeviceDescriptor = Adapter.DeviceDescriptor;
/// Re-exported `GPUSupportedFeatures` set wrapper.
pub const SupportedFeatures = Adapter.SupportedFeatures;
/// Re-exported `GPUSupportedLimits` wrapper.
pub const SupportedLimits = Adapter.SupportedLimits;
/// Re-exported `GPUError` wrapper.
pub const Error = Device.Error;
/// Re-exported `GPUDeviceLostInfo` wrapper.
pub const DeviceLostInfo = Device.DeviceLostInfo;
/// Re-exported `GPUCompilationInfo` wrapper.
pub const CompilationInfo = ShaderModule.CompilationInfo;
/// Re-exported `GPUCompilationMessage` wrapper.
pub const CompilationMessage = ShaderModule.CompilationMessage;

/// Bitmask flags for `GPUBufferDescriptor.usage`.
pub const BufferUsage = types.BufferUsage;
/// Bitmask flags for `GPUTextureDescriptor.usage`.
pub const TextureUsage = types.TextureUsage;
/// Bitmask flags for `GPUBindGroupLayoutEntry.visibility`.
pub const ShaderStage = types.ShaderStage;
/// Bitmask flags for `GPUBuffer.mapAsync`.
pub const MapMode = types.MapMode;
/// Bitmask flags for `GPUColorTargetState.writeMask`.
pub const ColorWrite = types.ColorWrite;

/// Adapter power preference enum (`low-power`, `high-performance`).
pub const PowerPreference = types.PowerPreference;
/// Canvas alpha compositing mode enum (`opaque`, `premultiplied`).
pub const CanvasAlphaMode = types.CanvasAlphaMode;
/// WebGPU `GPUTextureFormat` enum.
pub const TextureFormat = types.TextureFormat;
/// WebGPU `GPUTextureDimension` enum (`1d`, `2d`, `3d`).
pub const TextureDimension = types.TextureDimension;
/// WebGPU `GPUTextureViewDimension` enum.
pub const TextureViewDimension = types.TextureViewDimension;
/// WebGPU `GPUTextureAspect` enum.
pub const TextureAspect = types.TextureAspect;
/// WebGPU `GPUBufferMapState` enum.
pub const BufferMapState = types.BufferMapState;
/// WebGPU `GPUPrimitiveTopology` enum.
pub const PrimitiveTopology = types.PrimitiveTopology;
/// WebGPU `GPUFrontFace` winding enum (`ccw`, `cw`).
pub const FrontFace = types.FrontFace;
/// WebGPU `GPUCullMode` enum (`none`, `front`, `back`).
pub const CullMode = types.CullMode;
/// WebGPU `GPUIndexFormat` enum (`uint16`, `uint32`).
pub const IndexFormat = types.IndexFormat;
/// WebGPU `GPUVertexFormat` enum.
pub const VertexFormat = types.VertexFormat;
/// WebGPU `GPUVertexStepMode` enum (`vertex`, `instance`).
pub const VertexStepMode = types.VertexStepMode;
/// WebGPU `GPUCompareFunction` enum.
pub const CompareFunction = types.CompareFunction;
/// WebGPU `GPUStencilOperation` enum.
pub const StencilOperation = types.StencilOperation;
/// WebGPU `GPUBlendFactor` enum.
pub const BlendFactor = types.BlendFactor;
/// WebGPU `GPUBlendOperation` enum.
pub const BlendOperation = types.BlendOperation;
/// Render-pass `GPULoadOp` enum (`load`, `clear`).
pub const LoadOp = types.LoadOp;
/// Render-pass `GPUStoreOp` enum (`store`, `discard`).
pub const StoreOp = types.StoreOp;
/// Sampler `GPUAddressMode` enum.
pub const AddressMode = types.AddressMode;
/// Sampler `GPUFilterMode` enum (`nearest`, `linear`).
pub const FilterMode = types.FilterMode;
/// Sampler `GPUMipmapFilterMode` enum (`nearest`, `linear`).
pub const MipmapFilterMode = types.MipmapFilterMode;
/// Bind-group `GPUBufferBindingType` enum.
pub const BufferBindingType = types.BufferBindingType;
/// Bind-group `GPUSamplerBindingType` enum.
pub const SamplerBindingType = types.SamplerBindingType;
/// Bind-group `GPUTextureSampleType` enum.
pub const TextureSampleType = types.TextureSampleType;
/// Bind-group `GPUStorageTextureAccess` enum.
pub const StorageTextureAccess = types.StorageTextureAccess;
/// Error scope `GPUErrorFilter` enum.
pub const ErrorFilter = types.ErrorFilter;
/// `GPUDeviceLostReason` enum (`unknown`, `destroyed`).
pub const DeviceLostReason = types.DeviceLostReason;
/// Shader `GPUCompilationMessageType` enum (`error`, `warning`, `info`).
pub const CompilationMessageType = types.CompilationMessageType;
/// Query-set `GPUQueryType` enum (`occlusion`, `timestamp`).
pub const QueryType = types.QueryType;

/// RGBA `GPUColor` value struct.
pub const Color = types.Color;
/// 3D `GPUExtent3D` dimensions struct.
pub const Extent3D = types.Extent3D;
/// 3D `GPUOrigin3D` coordinates struct.
pub const Origin3D = types.Origin3D;
/// 2D `GPUOrigin2D` coordinates struct.
pub const Origin2D = types.Origin2D;
/// Single-channel `GPUBlendComponent` struct.
pub const BlendComponent = types.BlendComponent;
/// Color + alpha `GPUBlendState` struct.
pub const BlendState = types.BlendState;
/// Buffer-copy `GPUTexelCopyBufferLayout` struct.
pub const TexelCopyBufferLayout = types.TexelCopyBufferLayout;
/// Buffer-copy `GPUTexelCopyBufferInfo` struct.
pub const TexelCopyBufferInfo = types.TexelCopyBufferInfo;
/// Texture-copy `GPUTexelCopyTextureInfo` struct.
pub const TexelCopyTextureInfo = types.TexelCopyTextureInfo;
/// External-image `GPUCopyExternalImageSourceInfo` struct.
pub const CopyExternalImageSourceInfo = types.CopyExternalImageSourceInfo;
/// External-image `GPUCopyExternalImageDestInfo` struct.
pub const CopyExternalImageDestInfo = types.CopyExternalImageDestInfo;

// File-level struct members
handle: webapi.Handle,
pub const @"null": WebGPU = .{ .handle = .null };

// Public functions
/// Returns `true` if `navigator.gpu` is available in the current environment
/// (requires a secure context and browser WebGPU support).
/// https://developer.mozilla.org/en-US/docs/Web/API/Navigator/gpu
pub fn isSupported() bool {
    const nav = zjb.global("navigator");
    const h = nav.get("gpu", webapi.Handle);
    defer h.release();
    return !h.isNull();
}

/// Acquires an owned `WebGPU` (`GPU`) handle from `navigator.gpu`, or `.null`
/// if WebGPU is not supported. Caller must `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/Navigator/gpu
pub fn fromNavigator() WebGPU {
    const h = zjb.global("navigator").get("gpu", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return fromHandle(h);
}

/// Wraps a non-null JS `GPU` handle.
pub fn fromHandle(handle: webapi.Handle) WebGPU {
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
        break :blk self.handle.call("requestAdapter", .{opt_h}, webapi.Handle);
    } else self.handle.call("requestAdapter", .{}, webapi.Handle);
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
    const fmt_h = self.handle.call("getPreferredCanvasFormat", .{}, webapi.Handle);
    defer fmt_h.release();
    if (fmt_h.isNull()) return "";
    return webapi.String.readHandle(fmt_h, buf);
}

/// Returns the `SupportedFeatures` set of supported WGSL language extensions
/// (`gpu.wgslLanguageFeatures`). Caller must `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPU/wgslLanguageFeatures
pub fn wgslLanguageFeatures(self: WebGPU) SupportedFeatures {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.get("wgslLanguageFeatures", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return SupportedFeatures.fromHandle(h);
}

// Extra classes
/// Options passed to `WebGPU.requestAdapter` (`GPURequestAdapterOptions`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPU/requestAdapter
pub const RequestAdapterOptions = struct {
    power_preference: ?PowerPreference = null,
    force_fallback_adapter: bool = false,
    feature_level: ?[]const u8 = null,

    /// Converts these options into a JS `GPURequestAdapterOptions` handle.
    pub fn toHandle(self: RequestAdapterOptions) webapi.Handle {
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
