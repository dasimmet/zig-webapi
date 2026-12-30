//! Type-safe wrapper for JavaScript `String` values and UTF-8 / `TextEncoder`
//! handle extraction helpers.
//! https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/String

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const String = @This();
const codec = webapi.codec;
const Uint8Array = webapi.Uint8Array;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": String = .{ .handle = .null };

// init
/// Allocates a JavaScript `String` from UTF-8 `text`.
/// Caller must `.release()` the returned wrapper when non-empty.
pub fn init(text: []const u8) String {
    std.debug.assert(@intFromPtr(text.ptr) != 0 or text.len == 0);
    return fromHandle(zjb.string(text));
}

// Public functions
/// Returns `true` if `String` is available in the current global scope.
pub fn isSupported() bool {
    const cls = zjb.ConstHandle.global.get("String", webapi.Handle);
    defer cls.release();
    return !cls.isNull();
}

/// Wraps a non-null JavaScript `String` handle.
pub fn fromHandle(handle: webapi.Handle) String {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: String) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: String) void {
    self.handle.release();
}

/// Returns the UTF-16 code unit length (`string.length`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/String/length
pub fn length(self: String) usize {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const raw = self.handle.get("length", f64);
    if (raw > 0.0 and raw < 9.0e15) {
        return @intFromFloat(raw);
    }
    return 0;
}

/// Encodes `self` into an owned UTF-8 `Uint8Array` via `TextEncoder.encode`.
/// Caller must `.release()` the returned `Uint8Array`.
pub fn encode(self: String) Uint8Array {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return Uint8Array.fromHandle(codec.encode(self.handle));
}

/// Decodes a `Uint8Array` into a JS `String` via `TextDecoder.decode`.
/// Caller must `.release()` the returned `String`.
pub fn decode(bytes: Uint8Array) String {
    std.debug.assert(!bytes.isNull());
    return decodeHandle(bytes.handle);
}

/// Decodes a JS `Uint8Array` handle into a JS `String` via `TextDecoder.decode`.
/// Caller must `.release()` the returned `String`.
pub fn decodeHandle(bytes_h: webapi.Handle) String {
    std.debug.assert(!bytes_h.isNull());
    std.debug.assert(@backingInt(bytes_h) != 0);
    return fromHandle(codec.decode(bytes_h));
}

/// Encodes `self` to UTF-8 and copies the bytes into `buf`.
pub fn read(self: String, buf: []u8) []u8 {
    return readHandle(self.handle, buf);
}

/// Encodes `self` to UTF-8 into a newly allocated slice owned by the caller.
pub fn readAlloc(self: String, allocator: std.mem.Allocator) ![]u8 {
    return try readHandleAlloc(allocator, self.handle);
}

/// Encodes `self` to UTF-8 into `writer`.
pub fn readWriter(
    self: String,
    writer: *std.Io.Writer,
) std.Io.Writer.Error!void {
    return try readHandleWriter(self.handle, writer);
}

/// Encodes a JavaScript string handle `h` to UTF-8 using `TextEncoder` and
/// copies the bytes directly into the caller-provided buffer `buf` without
/// heap allocations. Returns the sliced slice.
pub fn readHandle(h: webapi.Handle, buf: []u8) []u8 {
    if (h.isNull()) return "";
    const encoded = codec.encode(h);
    defer encoded.release();

    const len = encoded.get("length", i32);
    if (len <= 0) return "";
    const ulen: usize = @intCast(len);
    if (buf.len < ulen) {
        std.log.err(
            "readHandle cannot fit {d} into a buffer sized {d}",
            .{ ulen, buf.len },
        );
        @panic("readHandle buffer overflow");
    }
    const view = Uint8Array.viewOf(buf);
    defer view.release();
    view.set(encoded);

    return buf[0..ulen];
}

/// Encodes a JavaScript string handle `h` to UTF-8 and allocates a fresh slice
/// sized to the exact string length using `allocator`.
pub fn readHandleAlloc(
    allocator: std.mem.Allocator,
    h: webapi.Handle,
) ![]u8 {
    if (h.isNull()) return error.NullHandle;
    const encoded = codec.encode(h);
    defer encoded.release();
    const len = encoded.get("length", i32);
    if (len <= 0) return "";
    const ulen: usize = @intCast(len);
    const buf = try allocator.alloc(u8, ulen);
    errdefer allocator.free(buf);
    return readHandle(h, buf);
}

/// Encodes a JavaScript string handle `h` to UTF-8 and writes the bytes into
/// `writer` (e.g. `&alloc_writer.writer` from `std.Io.Writer.Allocating`).
pub fn readHandleWriter(
    h: webapi.Handle,
    writer: *std.Io.Writer,
) std.Io.Writer.Error!void {
    if (h.isNull()) return;
    const encoded = codec.encode(h);
    defer encoded.release();
    const raw_len = encoded.get("length", i32);
    if (raw_len <= 0) return;
    const ulen: usize = @intCast(raw_len);

    const allocating_vtable =
        (std.Io.Writer.Allocating.init(undefined)).writer.vtable;
    if (writer.unusedCapacityLen() >= ulen or
        writer.vtable == allocating_vtable)
    {
        const dest = try writer.writableSlice(ulen);
        const view = Uint8Array.viewOf(dest);
        defer view.release();
        view.set(encoded);
        return;
    }

    const src_arr = Uint8Array.fromHandle(encoded);
    var offset: usize = 0;
    var chunk_buf: [512]u8 = undefined;
    while (offset < ulen) {
        const n = @min(ulen - offset, chunk_buf.len);
        const sub = src_arr.subarray(offset, offset + n);
        defer sub.release();
        sub.copyTo(chunk_buf[0..n]);
        try writer.writeAll(chunk_buf[0..n]);
        offset += n;
    }
}

/// Concatenates multiple JavaScript string handles in `h_arr` into a single
/// caller-provided buffer `buf` without heap allocations. Returns the slice.
pub fn readHandles(h_arr: []const webapi.Handle, buf: []u8) []u8 {
    var size: usize = 0;
    for (h_arr) |h| {
        const s = readHandle(h, buf[size..]);
        size += s.len;
    }
    return buf[0..size];
}
