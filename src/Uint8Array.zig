//! Type-safe wrapper for the JavaScript `Uint8Array` typed array and
//! `ArrayBuffer` byte-transfer helpers.
//! https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Uint8Array

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const Uint8Array = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Uint8Array = .{ .handle = .null };

// init
/// Allocates a new zero-initialized JavaScript `Uint8Array` of `byte_len`
/// bytes. Caller must `.release()` the returned wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Uint8Array/Uint8Array
pub fn init(byte_len: usize) Uint8Array {
    std.debug.assert(byte_len <= max_byte_len);
    const h = zjb.global("Uint8Array").new(.{
        @as(f64, @floatFromInt(byte_len)),
    });
    std.debug.assert(!h.isNull());
    std.debug.assert(@backingInt(h) != 0);
    return fromHandle(h);
}

// Public functions
/// Returns `true` if `Uint8Array` is available in the current global scope.
pub fn isSupported() bool {
    const cls = zjb.ConstHandle.global.get("Uint8Array", webapi.Handle);
    defer cls.release();
    return !cls.isNull();
}

/// Wraps a non-null JavaScript `Uint8Array` handle.
pub fn fromHandle(handle: webapi.Handle) Uint8Array {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Allocates an independent JavaScript `Uint8Array` of exact size `data.len`
/// and copies `data` into it. Detaches the stored buffer from WebAssembly
/// linear memory so Structured Clone and async APIs stay safe across memory
/// growth. Caller must `.release()` the returned wrapper.
pub fn fromBytes(data: []const u8) Uint8Array {
    std.debug.assert(@intFromPtr(data.ptr) != 0 or data.len == 0);
    std.debug.assert(data.len <= max_byte_len);

    const standalone = init(data.len);
    if (data.len > 0) {
        standalone.setBytes(data);
    }
    return standalone;
}

/// Returns a temporary zero-copy JS `Uint8Array` view directly over `data` in
/// WebAssembly linear memory. Valid only synchronously until linear memory
/// grows. Caller must `.release()` the returned wrapper.
pub fn viewOf(data: []const u8) Uint8Array {
    std.debug.assert(@intFromPtr(data.ptr) != 0 or data.len == 0);
    std.debug.assert(data.len <= max_byte_len);
    return fromHandle(zjb.u8ArrayView(data));
}

/// Constructs a `Uint8Array` view over `buffer_h` (`new Uint8Array(buffer)`).
/// Caller must `.release()` the returned wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Uint8Array/Uint8Array
pub fn fromArrayBuffer(buffer_h: webapi.Handle) Uint8Array {
    std.debug.assert(!buffer_h.isNull());
    std.debug.assert(@backingInt(buffer_h) != 0);
    return fromHandle(zjb.global("Uint8Array").new(.{buffer_h}));
}

/// Constructs a `Uint8Array` view over `buffer_h` starting at `byte_offset`.
/// Caller must `.release()` the returned wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Uint8Array/Uint8Array
pub fn fromArrayBufferOffset(
    buffer_h: webapi.Handle,
    byte_offset: usize,
) Uint8Array {
    std.debug.assert(!buffer_h.isNull());
    std.debug.assert(@backingInt(buffer_h) != 0);
    return fromHandle(zjb.global("Uint8Array").new(.{
        buffer_h,
        @as(f64, @floatFromInt(byte_offset)),
    }));
}

/// Constructs a `Uint8Array` view over `byte_len` bytes of `buffer_h` starting
/// at `byte_offset`. Caller must `.release()` the returned wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Uint8Array/Uint8Array
pub fn fromArrayBufferSlice(
    buffer_h: webapi.Handle,
    byte_offset: usize,
    byte_len: usize,
) Uint8Array {
    std.debug.assert(!buffer_h.isNull());
    std.debug.assert(@backingInt(buffer_h) != 0);
    return fromHandle(zjb.global("Uint8Array").new(.{
        buffer_h,
        @as(f64, @floatFromInt(byte_offset)),
        @as(f64, @floatFromInt(byte_len)),
    }));
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Uint8Array) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Uint8Array) void {
    self.handle.release();
}

/// Returns the number of elements (`uint8Array.length`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/TypedArray/length
pub fn len(self: Uint8Array) usize {
    return readUsizeProp(self.handle, "length");
}

/// Returns the length in bytes (`uint8Array.byteLength`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/TypedArray/byteLength
pub fn byteLength(self: Uint8Array) usize {
    return readUsizeProp(self.handle, "byteLength");
}

/// Returns the byte offset into the underlying `ArrayBuffer` (`uint8Array.byteOffset`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/TypedArray/byteOffset
pub fn byteOffset(self: Uint8Array) usize {
    return readUsizeProp(self.handle, "byteOffset");
}

/// Returns an owned JS handle to the underlying `ArrayBuffer` (`uint8Array.buffer`).
/// Caller must `.release()` the returned handle.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/TypedArray/buffer
pub fn buffer(self: Uint8Array) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("buffer", webapi.Handle);
}

/// Copies elements from JS array or typed-array handle `src` into `self` at
/// offset 0.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/TypedArray/set
pub fn set(self: Uint8Array, src: webapi.Handle) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!src.isNull());
    self.handle.call("set", .{src}, void);
}

/// Copies elements from JS array or typed-array handle `src` into `self`
/// starting at `offset`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/TypedArray/set
pub fn setWithOffset(self: Uint8Array, src: webapi.Handle, offset: usize) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!src.isNull());
    self.handle.call(
        "set",
        .{ src, @as(f64, @floatFromInt(offset)) },
        void,
    );
}

/// Copies `src` bytes from Zig memory into `self` starting at offset 0.
pub fn setBytes(self: Uint8Array, src: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    if (src.len == 0) return;
    const src_view = viewOf(src);
    defer src_view.release();
    self.set(src_view.handle);
}

/// Copies bytes from `self` into `dst` (up to `dst.len` bytes).
pub fn copyTo(self: Uint8Array, dst: []u8) void {
    std.debug.assert(!self.handle.isNull());
    if (dst.len == 0) return;
    const dst_view = viewOf(dst);
    defer dst_view.release();
    dst_view.set(self.handle);
}

/// Returns the byte at `index` (`uint8Array[index]`).
pub fn indexGet(self: Uint8Array, index: usize) u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const raw = self.handle.indexGet(@as(f64, @floatFromInt(index)), i32);
    return @intCast(raw & 0xFF);
}

/// Writes `value` at `index` (`uint8Array[index] = value`).
pub fn indexSet(self: Uint8Array, index: usize, value: u8) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.indexSet(@as(f64, @floatFromInt(index)), @as(i32, value));
}

/// Returns the first index of `value` in `self`, or `null` if not found.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/TypedArray/indexOf
pub fn indexOf(self: Uint8Array, value: u8) ?usize {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const idx = self.handle.call("indexOf", .{@as(i32, value)}, i32);
    return if (idx >= 0) @intCast(idx) else null;
}

/// Returns a new `Uint8Array` view sharing the same `ArrayBuffer` over
/// `[start, end)`. Caller must `.release()` the returned wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/TypedArray/subarray
pub fn subarray(self: Uint8Array, start: usize, end: ?usize) Uint8Array {
    std.debug.assert(!self.handle.isNull());
    const h = if (end) |e|
        self.handle.call(
            "subarray",
            .{ @as(f64, @floatFromInt(start)), @as(f64, @floatFromInt(e)) },
            webapi.Handle,
        )
    else
        self.handle.call(
            "subarray",
            .{@as(f64, @floatFromInt(start))},
            webapi.Handle,
        );
    return fromHandle(h);
}

/// Returns a new `Uint8Array` copying `[start, end)` into a new `ArrayBuffer`.
/// Caller must `.release()` the returned wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/TypedArray/slice
pub fn slice(self: Uint8Array, start: usize, end: ?usize) Uint8Array {
    std.debug.assert(!self.handle.isNull());
    const h = if (end) |e|
        self.handle.call(
            "slice",
            .{ @as(f64, @floatFromInt(start)), @as(f64, @floatFromInt(e)) },
            webapi.Handle,
        )
    else
        self.handle.call(
            "slice",
            .{@as(f64, @floatFromInt(start))},
            webapi.Handle,
        );
    return fromHandle(h);
}

/// Extracts raw bytes from a binary `ArrayBuffer`/`Uint8Array` handle into
/// `dst`.
pub fn bytesFromHandle(dst: []u8, data_h: webapi.Handle) !void {
    if (data_h.isNull()) return error.NullHandle;
    if (dst.len == 0) return;
    std.debug.assert(@intFromPtr(dst.ptr) != 0);

    const src_view = fromArrayBuffer(data_h);
    defer src_view.release();
    src_view.copyTo(dst);
}

/// Extracts raw bytes from a binary `ArrayBuffer`/`Uint8Array` handle into a
/// newly allocated slice owned by the caller.
pub fn bytesFromHandleAlloc(
    allocator: std.mem.Allocator,
    data_h: webapi.Handle,
) ![]u8 {
    if (data_h.isNull()) return error.NullHandle;

    const byte_len = data_h.get("byteLength", i32);
    if (byte_len > 0) {
        const ulen: usize = @intCast(byte_len);
        const buf = try allocator.alloc(u8, ulen);
        errdefer allocator.free(buf);
        try bytesFromHandle(buf, data_h);
        return buf;
    }
    return try allocator.alloc(u8, 0);
}

/// Copies `dst.len` bytes from a JS `ArrayBuffer` (or `SharedArrayBuffer`)
/// `buffer_h` starting at `offset` directly into `dst` without creating an
/// intermediate JS copy.
pub fn bytesFromArrayBuffer(
    dst: []u8,
    buffer_h: webapi.Handle,
    offset: usize,
) !void {
    if (buffer_h.isNull()) return error.NullHandle;
    if (dst.len == 0) return;
    std.debug.assert(@intFromPtr(dst.ptr) != 0);

    const src_view = fromArrayBufferSlice(buffer_h, offset, dst.len);
    defer src_view.release();
    src_view.copyTo(dst);
}

/// Allocates a slice of `byte_len` bytes and copies `byte_len` bytes from a JS
/// `ArrayBuffer` (or `SharedArrayBuffer`) `buffer_h` starting at `offset`.
pub fn bytesFromArrayBufferAlloc(
    allocator: std.mem.Allocator,
    buffer_h: webapi.Handle,
    offset: usize,
    byte_len: usize,
) ![]u8 {
    if (buffer_h.isNull()) return error.NullHandle;
    if (byte_len == 0) return try allocator.alloc(u8, 0);

    const out = try allocator.alloc(u8, byte_len);
    errdefer allocator.free(out);
    try bytesFromArrayBuffer(out, buffer_h, offset);
    return out;
}

/// Reads a NUL-terminated byte string from a JS `ArrayBuffer` (or
/// `SharedArrayBuffer`) `buffer_h` starting at `offset` into an allocated slice
/// (excluding the NUL byte).
pub fn cStringFromArrayBufferAlloc(
    allocator: std.mem.Allocator,
    buffer_h: webapi.Handle,
    offset: usize,
) ![]u8 {
    if (buffer_h.isNull()) return error.NullHandle;

    const view = fromArrayBufferOffset(buffer_h, offset);
    defer view.release();
    const count = view.indexOf(0) orelse return try allocator.alloc(u8, 0);
    if (count == 0) return try allocator.alloc(u8, 0);
    return bytesFromArrayBufferAlloc(allocator, buffer_h, offset, count);
}

/// Writes `src` bytes into a JS `ArrayBuffer` (or `SharedArrayBuffer`)
/// `buffer_h` starting at `offset`.
pub fn writeBytesToArrayBuffer(
    buffer_h: webapi.Handle,
    offset: usize,
    src: []const u8,
) !void {
    if (buffer_h.isNull()) return error.NullHandle;
    if (src.len == 0) return;
    std.debug.assert(@intFromPtr(src.ptr) != 0);

    const dst_view = fromArrayBufferSlice(buffer_h, offset, src.len);
    defer dst_view.release();
    dst_view.setBytes(src);
}

/// Copies `byte_len` bytes from a JS array-like byte view handle `src_h` into
/// a JS `ArrayBuffer` `buffer_h` starting at `offset`.
pub fn writeHandleToArrayBuffer(
    buffer_h: webapi.Handle,
    offset: usize,
    byte_len: usize,
    src_h: webapi.Handle,
) !void {
    if (buffer_h.isNull() or src_h.isNull()) return error.NullHandle;
    if (byte_len == 0) return;

    const dst_view = fromArrayBufferSlice(buffer_h, offset, byte_len);
    defer dst_view.release();
    dst_view.set(src_h);
}

/// Writes a single byte `value` into a JS `ArrayBuffer` `buffer_h` at `offset`.
pub fn writeByteToArrayBuffer(
    buffer_h: webapi.Handle,
    offset: usize,
    value: u8,
) !void {
    if (buffer_h.isNull()) return error.NullHandle;

    const dst_view = fromArrayBufferSlice(buffer_h, offset, 1);
    defer dst_view.release();
    dst_view.indexSet(0, value);
}

// Private declarations
const max_byte_len: usize = 1024 * 1024 * 512;

fn readUsizeProp(h: webapi.Handle, comptime prop: []const u8) usize {
    std.debug.assert(!h.isNull());
    std.debug.assert(@backingInt(h) != 0);
    const raw = h.get(prop, f64);
    if (raw > 0.0 and raw < 9.0e15) {
        return @intFromFloat(raw);
    }
    return 0;
}
