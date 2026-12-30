//! Type-safe wrapper for the Compression Streams API `CompressionStream`.
//! https://developer.mozilla.org/en-US/docs/Web/API/CompressionStream

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");
const DecompressionStream = @import("DecompressionStream.zig");

// Shortcuts on imports
const CompressionStream = @This();
const zjb = webapi.zjb;

/// Compression algorithm formats supported by `CompressionStream`.
pub const CompressionFormat = DecompressionStream.CompressionFormat;
/// Re-exported `ReadableStream` wrapper.
pub const ReadableStream = DecompressionStream.ReadableStream;
/// Re-exported `WritableStream` wrapper.
pub const WritableStream = DecompressionStream.WritableStream;
/// Re-exported `WritableStreamDefaultWriter` wrapper.
pub const WritableStreamDefaultWriter =
    DecompressionStream.WritableStreamDefaultWriter;

// File-level struct members
/// Underlying JavaScript `CompressionStream` handle.
handle: webapi.Handle,
pub const @"null": CompressionStream = .{ .handle = .null };

// init
/// Creates a new `CompressionStream` for the given `CompressionFormat`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CompressionStream/CompressionStream
pub fn init(format: CompressionFormat) CompressionStream {
    const h = zjb.global("CompressionStream").new(.{
        webapi.constTagName(format),
    });
    std.debug.assert(!h.isNull());
    std.debug.assert(@backingInt(h) != 0);
    return .fromHandle(h);
}

/// Attempts to construct a `CompressionStream` for `format` via
/// `webapi.js.tryConstruct`, returning `null` if the host browser does not
/// support `format` (e.g. `brotli` or `zstd`).
pub fn tryInit(format: CompressionFormat) ?CompressionStream {
    const args = webapi.Array.init();
    defer args.release();
    args.push(webapi.constTagName(format));
    const h = webapi.js.tryConstruct(
        zjb.global("CompressionStream"),
        args,
    ) orelse return null;
    return .fromHandle(h);
}

// Public functions

/// Wraps an existing non-null JavaScript `CompressionStream` handle.
pub fn fromHandle(handle: webapi.Handle) CompressionStream {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: CompressionStream) bool {
    return self.handle.isNull();
}

/// Releases the underlying JavaScript `CompressionStream` handle.
pub fn release(self: CompressionStream) void {
    self.handle.release();
}

/// Returns the `ReadableStream` emitting compressed output chunks.
/// https://developer.mozilla.org/en-US/docs/Web/API/CompressionStream/readable
pub fn readable(self: CompressionStream) ReadableStream {
    std.debug.assert(!self.handle.isNull());
    const r = self.handle.get("readable", webapi.Handle);
    std.debug.assert(!r.isNull());
    return .fromHandle(r);
}

/// Returns the `WritableStream` accepting uncompressed input chunks.
/// https://developer.mozilla.org/en-US/docs/Web/API/CompressionStream/writable
pub fn writable(self: CompressionStream) WritableStream {
    std.debug.assert(!self.handle.isNull());
    const w = self.handle.get("writable", webapi.Handle);
    std.debug.assert(!w.isNull());
    return .fromHandle(w);
}

/// Compresses `bytes` using `format` and returns a `Fetch.Response`
/// whose `.arrayBuffer()` Promise yields the compressed bytes.
pub fn compress(
    format: CompressionFormat,
    bytes: []const u8,
) webapi.Fetch.Response {
    return DecompressionStream.transformBytes(
        "CompressionStream",
        format,
        bytes,
    );
}

/// Compresses a JS buffer/TypedArray handle using `format` and returns a
/// `Fetch.Response` whose `.arrayBuffer()` Promise yields the compressed bytes.
pub fn compressHandle(
    format: CompressionFormat,
    bytes_handle: webapi.Handle,
) webapi.Fetch.Response {
    return DecompressionStream.transformHandle(
        "CompressionStream",
        format,
        bytes_handle,
    );
}
