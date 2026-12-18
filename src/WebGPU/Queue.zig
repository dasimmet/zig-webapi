//! Type-safe wrapper for `GPUQueue` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUQueue

// 1. Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const Buffer = @import("Buffer.zig");
const CommandBuffer = @import("CommandBuffer.zig");
const types = @import("types.zig");

// 2. Shortcuts on imports
const Queue = @This();
const Promise = webapi.Promise;
const zjb = webapi.zjb;

// 3. File-level struct members
handle: zjb.Handle,
pub const @"null": Queue = .{ .handle = .null };

// 7. Public functions
/// Wraps a non-null JS `GPUQueue` handle.
pub fn fromHandle(handle: zjb.Handle) Queue {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Queue) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Queue) void {
    self.handle.release();
}

/// Copies `queue.label` into `buf`.
pub fn label(self: Queue, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `queue.label`.
pub fn setLabel(self: Queue, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

/// Schedules execution of `command_buffers` on the GPU (`queue.submit`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUQueue/submit
pub fn submit(self: Queue, command_buffers: []const CommandBuffer) void {
    std.debug.assert(!self.handle.isNull());
    const arr = zjb.global("Array").new(.{});
    defer arr.release();
    for (command_buffers) |cb| {
        std.debug.assert(!cb.isNull());
        arr.call("push", .{cb.handle}, void);
    }
    self.handle.call("submit", .{arr}, void);
}

/// Returns a `Promise` resolving when all currently submitted work finishes
/// (`queue.onSubmittedWorkDone`). Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUQueue/onSubmittedWorkDone
pub fn onSubmittedWorkDone(self: Queue) Promise.Typed(void) {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const p = self.handle.call("onSubmittedWorkDone", .{}, zjb.Handle);
    if (p.isNull()) {
        p.release();
        return .{ .promise = .null };
    }
    return .fromHandle(p);
}

/// Writes raw bytes from `data` into `buffer` at `buffer_offset` (`queue.writeBuffer`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUQueue/writeBuffer
pub fn writeBuffer(
    self: Queue,
    buffer: Buffer,
    buffer_offset: u64,
    data: []const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!buffer.isNull());
    if (data.len == 0) return;
    const view = webapi.Uint8Array.viewOf(data);
    defer view.release();
    self.handle.call(
        "writeBuffer",
        .{ buffer.handle, types.jsNum(buffer_offset), view.handle },
        void,
    );
}

/// Convenience helper writing any typed Zig slice into `buffer` via `writeBuffer`.
pub fn writeBufferSlice(
    self: Queue,
    buffer: Buffer,
    buffer_offset: u64,
    slice: anytype,
) void {
    self.writeBuffer(buffer, buffer_offset, std.mem.sliceAsBytes(slice));
}

/// Writes texel bytes from `data` into a texture (`queue.writeTexture`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUQueue/writeTexture
pub fn writeTexture(
    self: Queue,
    destination: types.TexelCopyTextureInfo,
    data: []const u8,
    data_layout: types.TexelCopyBufferLayout,
    size: types.Extent3D,
) void {
    std.debug.assert(!self.handle.isNull());
    const dst_h = destination.toHandle();
    defer dst_h.release();
    const view = webapi.Uint8Array.viewOf(data);
    defer view.release();
    const layout_h = data_layout.toHandle();
    defer layout_h.release();
    const sz_h = size.toHandle();
    defer sz_h.release();
    self.handle.call(
        "writeTexture",
        .{ dst_h, view.handle, layout_h, sz_h },
        void,
    );
}

/// Copies an external image (`HTMLCanvasElement`, `ImageBitmap`, `HTMLVideoElement`)
/// into a `Texture` (`queue.copyExternalImageToTexture`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUQueue/copyExternalImageToTexture
pub fn copyExternalImageToTexture(
    self: Queue,
    source: types.CopyExternalImageSourceInfo,
    destination: types.CopyExternalImageDestInfo,
    copy_size: types.Extent3D,
) void {
    std.debug.assert(!self.handle.isNull());
    const src_h = source.toHandle();
    defer src_h.release();
    const dst_h = destination.toHandle();
    defer dst_h.release();
    const sz_h = copy_size.toHandle();
    defer sz_h.release();
    self.handle.call(
        "copyExternalImageToTexture",
        .{ src_h, dst_h, sz_h },
        void,
    );
}
