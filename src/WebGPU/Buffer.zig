//! Type-safe wrapper for `GPUBuffer` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer

// 1. Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const types = @import("types.zig");

// 2. Shortcuts on imports
const Buffer = @This();
const Promise = webapi.Promise;
const zjb = webapi.zjb;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": Buffer = .{ .handle = .null };

// 7. Public functions
/// Wraps a non-null JS `GPUBuffer` handle.
pub fn fromHandle(handle: zjb.Handle) Buffer {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Buffer) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Buffer) void {
    self.handle.release();
}

/// Returns the buffer size in bytes (`buffer.size`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer/size
pub fn size(self: Buffer) u64 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return types.readU64Prop(self.handle, "size");
}

/// Returns the buffer usage bitmask (`buffer.usage`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer/usage
pub fn usage(self: Buffer) u32 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return types.readU32Prop(self.handle, "usage");
}

/// Returns the current mapping state (`buffer.mapState`), or `null` if unknown.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer/mapState
pub fn mapState(self: Buffer) ?types.BufferMapState {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    var buf: [16]u8 = undefined;
    const s = types.readStringProp(self.handle, "mapState", &buf);
    return std.meta.stringToEnum(types.BufferMapState, s);
}

/// Copies `buffer.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer/label
pub fn label(self: Buffer, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `buffer.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer/label
pub fn setLabel(self: Buffer, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

/// Maps the buffer range asynchronously (`buffer.mapAsync`).
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer/mapAsync
pub fn mapAsync(
    self: Buffer,
    mode: u32,
    offset: ?u64,
    size_bytes: ?u64,
) Promise.Typed(void) {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(mode != 0);
    const p = if (size_bytes) |sz|
        self.handle.call(
            "mapAsync",
            .{ types.jsNum(mode), types.jsNum(offset orelse 0), types.jsNum(sz) },
            zjb.Handle,
        )
    else if (offset) |off|
        self.handle.call(
            "mapAsync",
            .{ types.jsNum(mode), types.jsNum(off) },
            zjb.Handle,
        )
    else
        self.handle.call("mapAsync", .{types.jsNum(mode)}, zjb.Handle);
    if (p.isNull()) {
        p.release();
        return .{ .promise = .null };
    }
    return .fromHandle(p);
}

/// Returns an owned JS `ArrayBuffer` handle for the mapped range (`buffer.getMappedRange`).
/// Caller must `.release()` the returned handle.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer/getMappedRange
pub fn getMappedRange(
    self: Buffer,
    offset: ?u64,
    size_bytes: ?u64,
) zjb.Handle {
    std.debug.assert(!self.handle.isNull());
    if (size_bytes) |sz| {
        return self.handle.call(
            "getMappedRange",
            .{ types.jsNum(offset orelse 0), types.jsNum(sz) },
            zjb.Handle,
        );
    }
    if (offset) |off| {
        return self.handle.call(
            "getMappedRange",
            .{types.jsNum(off)},
            zjb.Handle,
        );
    }
    return self.handle.call("getMappedRange", .{}, zjb.Handle);
}

/// Copies `data` into the currently mapped range starting at `offset`.
pub fn writeMappedRange(self: Buffer, offset: u64, data: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    if (data.len == 0) return;
    const ab = self.getMappedRange(offset, @as(u64, data.len));
    if (ab.isNull()) {
        ab.release();
        return;
    }
    defer ab.release();

    const dst = zjb.global("Uint8Array").new(.{ab});
    defer dst.release();
    const src = zjb.u8ArrayView(data);
    defer src.release();
    dst.call("set", .{src}, void);
}

/// Copies bytes from the currently mapped range starting at `offset` into `out`.
pub fn readMappedRange(self: Buffer, offset: u64, out: []u8) void {
    std.debug.assert(!self.handle.isNull());
    if (out.len == 0) return;
    const ab = self.getMappedRange(offset, @as(u64, out.len));
    if (ab.isNull()) {
        ab.release();
        return;
    }
    defer ab.release();
    webapi.bytesFromHandle(out, ab) catch {};
}

/// Unmaps the mapped range of the buffer (`buffer.unmap`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer/unmap
pub fn unmap(self: Buffer) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("unmap", .{}, void);
}

/// Destroys the GPU buffer (`buffer.destroy`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUBuffer/destroy
pub fn destroy(self: Buffer) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("destroy", .{}, void);
}

// 8. Extra classes
/// Buffer creation descriptor (`GPUBufferDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createBuffer
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    size: u64,
    usage: u32,
    mapped_at_creation: bool = false,

    /// Converts this descriptor into a JS `GPUBufferDescriptor` object handle.
    pub fn toHandle(self: Descriptor) zjb.Handle {
        std.debug.assert(self.usage != 0);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        types.setU64(obj, "size", self.size);
        types.setU32(obj, "usage", self.usage);
        if (self.mapped_at_creation) {
            obj.set("mappedAtCreation", true);
        }
        return obj;
    }
};
