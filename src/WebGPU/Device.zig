//! Type-safe wrapper for `GPUDevice`, `GPUError`, and `GPUDeviceLostInfo`
//! (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const Adapter = @import("Adapter.zig");
const BindGroup = @import("BindGroup.zig");
const BindGroupLayout = @import("BindGroupLayout.zig");
const Buffer = @import("Buffer.zig");
const CommandEncoder = @import("CommandEncoder.zig");
const ComputePipeline = @import("ComputePipeline.zig");
const PipelineLayout = @import("PipelineLayout.zig");
const QuerySet = @import("QuerySet.zig");
const Queue = @import("Queue.zig");
const RenderBundleEncoder = @import("RenderBundleEncoder.zig");
const RenderPipeline = @import("RenderPipeline.zig");
const Sampler = @import("Sampler.zig");
const ShaderModule = @import("ShaderModule.zig");
const Texture = @import("Texture.zig");
const types = @import("types.zig");

// Shortcuts on imports
const Device = @This();
const Event = webapi.Event;
const Promise = webapi.Promise;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Device = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `GPUDevice` handle.
pub fn fromHandle(handle: webapi.Handle) Device {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Device) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Device) void {
    self.handle.release();
}

/// Copies `device.label` into `buf`.
pub fn label(self: Device, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `device.label`.
pub fn setLabel(self: Device, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

/// Returns the device's primary `Queue` (`device.queue`).
/// Caller must `.release()` the returned `Queue`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/queue
pub fn queue(self: Device) Queue {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.get("queue", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return Queue.fromHandle(h);
}

/// Returns the `SupportedFeatures` enabled on this device (`device.features`).
/// Caller must `.release()` the returned handle.
pub fn features(self: Device) Adapter.SupportedFeatures {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.get("features", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return Adapter.SupportedFeatures.fromHandle(h);
}

/// Returns the `SupportedLimits` supported by this device (`device.limits`).
/// Caller must `.release()` the returned handle.
pub fn limits(self: Device) Adapter.SupportedLimits {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.get("limits", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return Adapter.SupportedLimits.fromHandle(h);
}

/// Returns a `Promise` resolving with `DeviceLostInfo` when the device is lost.
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/lost
pub fn lost(self: Device) Promise.Typed(DeviceLostInfo) {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.get("lost", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .{ .promise = .null };
    }
    return .fromHandle(h);
}

/// Destroys the logical GPU device (`device.destroy`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/destroy
pub fn destroy(self: Device) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("destroy", .{}, void);
}

/// Creates a `Buffer` (`device.createBuffer`).
/// Caller must `.release()` the returned `Buffer`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createBuffer
pub fn createBuffer(self: Device, descriptor: Buffer.Descriptor) Buffer {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const h = self.handle.call("createBuffer", .{desc_h}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return Buffer.fromHandle(h);
}

/// Creates a `Texture` (`device.createTexture`).
/// Caller must `.release()` the returned `Texture`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createTexture
pub fn createTexture(self: Device, descriptor: Texture.Descriptor) Texture {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const h = self.handle.call("createTexture", .{desc_h}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return Texture.fromHandle(h);
}

/// Creates a `Sampler` (`device.createSampler`).
/// Caller must `.release()` the returned `Sampler`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createSampler
pub fn createSampler(
    self: Device,
    descriptor: ?Sampler.Descriptor,
) Sampler {
    std.debug.assert(!self.handle.isNull());
    const h = if (descriptor) |desc| blk: {
        const desc_h = desc.toHandle();
        defer desc_h.release();
        break :blk self.handle.call("createSampler", .{desc_h}, webapi.Handle);
    } else self.handle.call("createSampler", .{}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return Sampler.fromHandle(h);
}

/// Creates a `ShaderModule` (`device.createShaderModule`).
/// Caller must `.release()` the returned `ShaderModule`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createShaderModule
pub fn createShaderModule(
    self: Device,
    descriptor: ShaderModule.Descriptor,
) ShaderModule {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const h = self.handle.call("createShaderModule", .{desc_h}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return ShaderModule.fromHandle(h);
}

/// Creates a `BindGroupLayout` (`device.createBindGroupLayout`).
/// Caller must `.release()` the returned `BindGroupLayout`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createBindGroupLayout
pub fn createBindGroupLayout(
    self: Device,
    descriptor: BindGroupLayout.Descriptor,
) BindGroupLayout {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const h = self.handle.call("createBindGroupLayout", .{desc_h}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return BindGroupLayout.fromHandle(h);
}

/// Creates a `BindGroup` (`device.createBindGroup`).
/// Caller must `.release()` the returned `BindGroup`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createBindGroup
pub fn createBindGroup(
    self: Device,
    descriptor: BindGroup.Descriptor,
) BindGroup {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const h = self.handle.call("createBindGroup", .{desc_h}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return BindGroup.fromHandle(h);
}

/// Creates a `PipelineLayout` (`device.createPipelineLayout`).
/// Caller must `.release()` the returned `PipelineLayout`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createPipelineLayout
pub fn createPipelineLayout(
    self: Device,
    descriptor: PipelineLayout.Descriptor,
) PipelineLayout {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const h = self.handle.call("createPipelineLayout", .{desc_h}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return PipelineLayout.fromHandle(h);
}

/// Creates a `RenderPipeline` synchronously (`device.createRenderPipeline`).
/// Caller must `.release()` the returned `RenderPipeline`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createRenderPipeline
pub fn createRenderPipeline(
    self: Device,
    descriptor: RenderPipeline.Descriptor,
) RenderPipeline {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const h = self.handle.call("createRenderPipeline", .{desc_h}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return RenderPipeline.fromHandle(h);
}

/// Creates a `RenderPipeline` asynchronously (`device.createRenderPipelineAsync`).
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createRenderPipelineAsync
pub fn createRenderPipelineAsync(
    self: Device,
    descriptor: RenderPipeline.Descriptor,
) Promise.Typed(RenderPipeline) {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const p = self.handle.call(
        "createRenderPipelineAsync",
        .{desc_h},
        webapi.Handle,
    );
    if (p.isNull()) {
        p.release();
        return .{ .promise = .null };
    }
    return .fromHandle(p);
}

/// Creates a `ComputePipeline` synchronously (`device.createComputePipeline`).
/// Caller must `.release()` the returned `ComputePipeline`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createComputePipeline
pub fn createComputePipeline(
    self: Device,
    descriptor: ComputePipeline.Descriptor,
) ComputePipeline {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const h = self.handle.call("createComputePipeline", .{desc_h}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return ComputePipeline.fromHandle(h);
}

/// Creates a `ComputePipeline` asynchronously (`device.createComputePipelineAsync`).
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createComputePipelineAsync
pub fn createComputePipelineAsync(
    self: Device,
    descriptor: ComputePipeline.Descriptor,
) Promise.Typed(ComputePipeline) {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const p = self.handle.call(
        "createComputePipelineAsync",
        .{desc_h},
        webapi.Handle,
    );
    if (p.isNull()) {
        p.release();
        return .{ .promise = .null };
    }
    return .fromHandle(p);
}

/// Creates a `CommandEncoder` (`device.createCommandEncoder`).
/// Caller must `.release()` the returned `CommandEncoder`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createCommandEncoder
pub fn createCommandEncoder(
    self: Device,
    descriptor: ?CommandEncoder.Descriptor,
) CommandEncoder {
    std.debug.assert(!self.handle.isNull());
    const h = if (descriptor) |desc| blk: {
        const desc_h = desc.toHandle();
        defer desc_h.release();
        break :blk self.handle.call("createCommandEncoder", .{desc_h}, webapi.Handle);
    } else self.handle.call("createCommandEncoder", .{}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return CommandEncoder.fromHandle(h);
}

/// Creates a `RenderBundleEncoder` (`device.createRenderBundleEncoder`).
/// Caller must `.release()` the returned `RenderBundleEncoder`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createRenderBundleEncoder
pub fn createRenderBundleEncoder(
    self: Device,
    descriptor: RenderBundleEncoder.Descriptor,
) RenderBundleEncoder {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const h = self.handle.call(
        "createRenderBundleEncoder",
        .{desc_h},
        webapi.Handle,
    );
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return RenderBundleEncoder.fromHandle(h);
}

/// Creates a `QuerySet` (`device.createQuerySet`).
/// Caller must `.release()` the returned `QuerySet`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createQuerySet
pub fn createQuerySet(
    self: Device,
    descriptor: QuerySet.Descriptor,
) QuerySet {
    std.debug.assert(!self.handle.isNull());
    const desc_h = descriptor.toHandle();
    defer desc_h.release();
    const h = self.handle.call("createQuerySet", .{desc_h}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return QuerySet.fromHandle(h);
}

/// Pushes an error scope onto the device error stack (`device.pushErrorScope`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/pushErrorScope
pub fn pushErrorScope(self: Device, filter: types.ErrorFilter) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("pushErrorScope", .{webapi.constTagName(filter)}, void);
}

/// Pops an error scope and returns a `Promise` resolving to `?Error`
/// (`device.popErrorScope`). Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/popErrorScope
pub fn popErrorScope(self: Device) Promise.Typed(?Error) {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const p = self.handle.call("popErrorScope", .{}, webapi.Handle);
    if (p.isNull()) {
        p.release();
        return .{ .promise = .null };
    }
    return .fromHandle(p);
}

/// Attaches a context-bound listener (e.g. `"uncapturederror"`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/uncapturederror_event
pub fn addEventListener(
    self: Device,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, Event.EventFor(event)) void,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(event.len > 0);
    webapi.boundEventListenerTyped(
        Context,
        Event.EventFor(event),
        event,
        self.handle,
        f,
        ctx,
    );
}

/// Attaches an owned-handle typed listener receiving `Event.EventFor(event)`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/uncapturederror_event
pub fn addEventListenerOwned(
    self: Device,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, Event.EventFor(event)) void,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(event.len > 0);
    webapi.boundEventListenerTypedOwned(
        Context,
        Event.EventFor(event),
        event,
        self.handle,
        f,
        ctx,
    );
}

// Extra classes
/// Wrapper for a `GPUError` instance (`GPUValidationError`,
/// `GPUOutOfMemoryError`, `GPUInternalError`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUError
pub const Error = struct {
    handle: webapi.Handle,
    pub const @"null": Error = .{ .handle = .null };

    /// Wraps a non-null JS `GPUError` handle.
    pub fn fromHandle(handle: webapi.Handle) Error {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: Error) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: Error) void {
        self.handle.release();
    }

    /// Copies `error.message` into `buf`.
    /// https://developer.mozilla.org/en-US/docs/Web/API/GPUError/message
    pub fn message(self: Error, buf: []u8) []u8 {
        return types.readStringProp(self.handle, "message", buf);
    }
};

/// Wrapper for `GPUDeviceLostInfo`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDeviceLostInfo
pub const DeviceLostInfo = struct {
    handle: webapi.Handle,
    pub const @"null": DeviceLostInfo = .{ .handle = .null };

    /// Wraps a non-null JS `GPUDeviceLostInfo` handle.
    pub fn fromHandle(handle: webapi.Handle) DeviceLostInfo {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: DeviceLostInfo) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: DeviceLostInfo) void {
        self.handle.release();
    }

    /// Returns the loss reason (`unknown` or `destroyed`), or `null` if
    /// unknown.
    pub fn reason(self: DeviceLostInfo) ?types.DeviceLostReason {
        std.debug.assert(!self.handle.isNull());
        var buf: [16]u8 = undefined;
        const s = types.readStringProp(self.handle, "reason", &buf);
        return std.meta.stringToEnum(types.DeviceLostReason, s);
    }

    /// Copies `lostInfo.message` into `buf`.
    pub fn message(self: DeviceLostInfo, buf: []u8) []u8 {
        return types.readStringProp(self.handle, "message", buf);
    }
};
