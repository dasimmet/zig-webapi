//! Type-safe wrapper for `GPUComputePipeline` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUComputePipeline

// 1. Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const BindGroupLayout = @import("BindGroupLayout.zig");
const RenderPipeline = @import("RenderPipeline.zig");
const ShaderModule = @import("ShaderModule.zig");
const types = @import("types.zig");

// 2. Shortcuts on imports
const ComputePipeline = @This();
const zjb = webapi.zjb;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": ComputePipeline = .{ .handle = .null };

// 7. Public functions
/// Wraps a non-null JS `GPUComputePipeline` handle.
pub fn fromHandle(handle: zjb.Handle) ComputePipeline {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: ComputePipeline) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: ComputePipeline) void {
    self.handle.release();
}

/// Copies `pipeline.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUComputePipeline/label
pub fn label(self: ComputePipeline, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `pipeline.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUComputePipeline/label
pub fn setLabel(self: ComputePipeline, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

/// Returns the `BindGroupLayout` at `index` (`pipeline.getBindGroupLayout`).
/// Caller must `.release()` the returned `BindGroupLayout`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUComputePipeline/getBindGroupLayout
pub fn getBindGroupLayout(self: ComputePipeline, index: u32) BindGroupLayout {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.call(
        "getBindGroupLayout",
        .{types.jsNum(index)},
        zjb.Handle,
    );
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return BindGroupLayout.fromHandle(h);
}

// 8. Extra classes
/// Compute shader stage configuration (`GPUProgrammableStage`).
pub const ProgrammableStage = struct {
    module: ShaderModule,
    entry_point: ?[]const u8 = null,

    /// Converts this stage into a JS `GPUProgrammableStage` handle.
    pub fn toHandle(self: ProgrammableStage) zjb.Handle {
        std.debug.assert(!self.module.isNull());
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        obj.set("module", self.module.handle);
        types.setOptStr(obj, "entryPoint", self.entry_point);
        return obj;
    }
};

/// Compute pipeline descriptor (`GPUComputePipelineDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createComputePipeline
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    layout: RenderPipeline.Layout = .auto,
    compute: ProgrammableStage,

    /// Converts this descriptor into a JS `GPUComputePipelineDescriptor` handle.
    pub fn toHandle(self: Descriptor) zjb.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        self.layout.applyTo(obj);
        const comp_h = self.compute.toHandle();
        defer comp_h.release();
        obj.set("compute", comp_h);
        return obj;
    }
};
