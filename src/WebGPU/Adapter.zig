//! Type-safe wrapper for `GPUAdapter`, `GPUAdapterInfo`,
//! `GPUSupportedFeatures`, and `GPUSupportedLimits` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUAdapter

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const Device = @import("Device.zig");
const types = @import("types.zig");

// Shortcuts on imports
const Adapter = @This();
const Promise = webapi.Promise;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Adapter = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `GPUAdapter` handle.
pub fn fromHandle(handle: webapi.Handle) Adapter {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Adapter) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Adapter) void {
    self.handle.release();
}

/// Returns the `SupportedFeatures` exposed by this adapter (`adapter.features`).
/// Caller must `.release()` the returned handle.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUAdapter/features
pub fn features(self: Adapter) SupportedFeatures {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.get("features", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return SupportedFeatures.fromHandle(h);
}

/// Returns the `SupportedLimits` exposed by this adapter (`adapter.limits`).
/// Caller must `.release()` the returned handle.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUAdapter/limits
pub fn limits(self: Adapter) SupportedLimits {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.get("limits", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return SupportedLimits.fromHandle(h);
}

/// Returns the `AdapterInfo` describing this physical GPU (`adapter.info`).
/// Caller must `.release()` the returned handle.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUAdapter/info
pub fn info(self: Adapter) AdapterInfo {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.get("info", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return AdapterInfo.fromHandle(h);
}

/// Returns `true` if this adapter is a software/fallback adapter.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUAdapter/isFallbackAdapter
pub fn isFallbackAdapter(self: Adapter) bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("isFallbackAdapter", bool);
}

/// Requests a logical `Device` from this adapter (`adapter.requestDevice`).
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUAdapter/requestDevice
pub fn requestDevice(
    self: Adapter,
    descriptor: ?DeviceDescriptor,
) Promise.Typed(Device) {
    std.debug.assert(!self.handle.isNull());
    const p = if (descriptor) |desc| blk: {
        const desc_h = desc.toHandle();
        defer desc_h.release();
        break :blk self.handle.call("requestDevice", .{desc_h}, webapi.Handle);
    } else self.handle.call("requestDevice", .{}, webapi.Handle);
    if (p.isNull()) {
        p.release();
        return .{ .promise = .null };
    }
    return .fromHandle(p);
}

// Extra classes
/// Limit override entry passed in `DeviceDescriptor.required_limits`.
pub const LimitEntry = struct {
    name: []const u8,
    value: u64,
};

/// Descriptor passed to `Adapter.requestDevice` (`GPUDeviceDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUAdapter/requestDevice
pub const DeviceDescriptor = struct {
    label: ?[]const u8 = null,
    required_features: []const []const u8 = &.{},
    required_limits: []const LimitEntry = &.{},
    default_queue_label: ?[]const u8 = null,

    /// Converts this descriptor into a JS `GPUDeviceDescriptor` handle.
    pub fn toHandle(self: DeviceDescriptor) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        if (self.required_features.len > 0) {
            const arr = zjb.global("Array").new(.{});
            defer arr.release();
            for (self.required_features) |feat| {
                const fs = zjb.string(feat);
                defer fs.release();
                arr.call("push", .{fs}, void);
            }
            obj.set("requiredFeatures", arr);
        }
        if (self.required_limits.len > 0) {
            const lim_obj = zjb.global("Object").new(.{});
            defer lim_obj.release();
            for (self.required_limits) |entry| {
                std.debug.assert(entry.name.len > 0);
                const key = zjb.string(entry.name);
                defer key.release();
                lim_obj.indexSet(key, types.jsNum(entry.value));
            }
            obj.set("requiredLimits", lim_obj);
        }
        if (self.default_queue_label) |q_lbl| {
            const q_obj = zjb.global("Object").new(.{});
            defer q_obj.release();
            types.setStr(q_obj, "label", q_lbl);
            obj.set("defaultQueue", q_obj);
        }
        return obj;
    }
};

/// Identifying metadata for an adapter (`GPUAdapterInfo`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUAdapterInfo
pub const AdapterInfo = struct {
    handle: webapi.Handle,
    pub const @"null": AdapterInfo = .{ .handle = .null };

    /// Wraps a non-null JS `GPUAdapterInfo` handle.
    pub fn fromHandle(handle: webapi.Handle) AdapterInfo {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: AdapterInfo) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: AdapterInfo) void {
        self.handle.release();
    }

    /// Copies `info.vendor` into `buf`.
    pub fn vendor(self: AdapterInfo, buf: []u8) []u8 {
        return types.readStringProp(self.handle, "vendor", buf);
    }

    /// Copies `info.architecture` into `buf`.
    pub fn architecture(self: AdapterInfo, buf: []u8) []u8 {
        return types.readStringProp(self.handle, "architecture", buf);
    }

    /// Copies `info.device` into `buf`.
    pub fn device(self: AdapterInfo, buf: []u8) []u8 {
        return types.readStringProp(self.handle, "device", buf);
    }

    /// Copies `info.description` into `buf`.
    pub fn description(self: AdapterInfo, buf: []u8) []u8 {
        return types.readStringProp(self.handle, "description", buf);
    }

    /// Returns `info.subgroupMinSize`.
    pub fn subgroupMinSize(self: AdapterInfo) u32 {
        return types.readU32Prop(self.handle, "subgroupMinSize");
    }

    /// Returns `info.subgroupMaxSize`.
    pub fn subgroupMaxSize(self: AdapterInfo) u32 {
        return types.readU32Prop(self.handle, "subgroupMaxSize");
    }

    /// Returns `info.isFallbackAdapter`.
    pub fn isFallbackAdapter(self: AdapterInfo) bool {
        std.debug.assert(!self.handle.isNull());
        return self.handle.get("isFallbackAdapter", bool);
    }
};

/// Readonly feature set (`GPUSupportedFeatures` / `WGSLLanguageFeatures`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUSupportedFeatures
pub const SupportedFeatures = struct {
    handle: webapi.Handle,
    pub const @"null": SupportedFeatures = .{ .handle = .null };

    /// Wraps a non-null JS `GPUSupportedFeatures` handle.
    pub fn fromHandle(handle: webapi.Handle) SupportedFeatures {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: SupportedFeatures) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: SupportedFeatures) void {
        self.handle.release();
    }

    /// Returns `true` if `feature` is present in the set (`features.has`).
    pub fn has(self: SupportedFeatures, feature: []const u8) bool {
        std.debug.assert(!self.handle.isNull());
        std.debug.assert(feature.len > 0);
        const s = zjb.string(feature);
        defer s.release();
        return self.handle.call("has", .{s}, bool);
    }

    /// Returns the number of supported features (`features.size`).
    pub fn size(self: SupportedFeatures) u32 {
        if (self.handle.isNull()) return 0;
        return types.readU32Prop(self.handle, "size");
    }
};

/// Hardware limits exposed by an adapter or device (`GPUSupportedLimits`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUSupportedLimits
pub const SupportedLimits = struct {
    handle: webapi.Handle,
    pub const @"null": SupportedLimits = .{ .handle = .null };

    /// Wraps a non-null JS `GPUSupportedLimits` handle.
    pub fn fromHandle(handle: webapi.Handle) SupportedLimits {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: SupportedLimits) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: SupportedLimits) void {
        self.handle.release();
    }

    /// Reads an arbitrary `u32` limit property by name.
    pub fn getU32(self: SupportedLimits, comptime prop: []const u8) u32 {
        return types.readU32Prop(self.handle, prop);
    }

    /// Reads an arbitrary `u64` limit property by name.
    pub fn getU64(self: SupportedLimits, comptime prop: []const u8) u64 {
        return types.readU64Prop(self.handle, prop);
    }

    /// Returns `limits.maxTextureDimension2D`.
    pub fn maxTextureDimension2D(self: SupportedLimits) u32 {
        return types.readU32Prop(self.handle, "maxTextureDimension2D");
    }

    /// Returns `limits.maxTextureDimension3D`.
    pub fn maxTextureDimension3D(self: SupportedLimits) u32 {
        return types.readU32Prop(self.handle, "maxTextureDimension3D");
    }

    /// Returns `limits.maxBufferSize`.
    pub fn maxBufferSize(self: SupportedLimits) u64 {
        return types.readU64Prop(self.handle, "maxBufferSize");
    }

    /// Returns `limits.maxStorageBufferBindingSize`.
    pub fn maxStorageBufferBindingSize(self: SupportedLimits) u64 {
        return types.readU64Prop(self.handle, "maxStorageBufferBindingSize");
    }

    /// Returns `limits.maxUniformBufferBindingSize`.
    pub fn maxUniformBufferBindingSize(self: SupportedLimits) u64 {
        return types.readU64Prop(self.handle, "maxUniformBufferBindingSize");
    }

    /// Returns `limits.maxComputeWorkgroupSizeX`.
    pub fn maxComputeWorkgroupSizeX(self: SupportedLimits) u32 {
        return types.readU32Prop(self.handle, "maxComputeWorkgroupSizeX");
    }

    /// Returns `limits.maxComputeInvocationsPerWorkgroup`.
    pub fn maxComputeInvocationsPerWorkgroup(self: SupportedLimits) u32 {
        return types.readU32Prop(
            self.handle,
            "maxComputeInvocationsPerWorkgroup",
        );
    }
};
