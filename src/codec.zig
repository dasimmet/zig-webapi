//! Cached singleton `TextEncoder` / `TextDecoder` helpers for UTF-8 conversion
//! and reusable multi-encoding `TextDecoder` wrapper.
//! https://developer.mozilla.org/en-US/docs/Web/API/Encoding_API

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const Array = webapi.Array;
const js = webapi.js;
const String = webapi.String;
const zjb = webapi.zjb;

// Types
/// Reusable wrapper around the standard `TextDecoder` API supporting any
/// WHATWG/ICU encoding label supported by the host runtime.
/// https://developer.mozilla.org/en-US/docs/Web/API/TextDecoder
pub const TextDecoder = struct {
    handle: webapi.Handle,
    pub const @"null": TextDecoder = .{ .handle = .null };

    /// Creates a UTF-8 `TextDecoder`. Caller must `.release()`.
    pub fn initUtf8() TextDecoder {
        return fromHandle(zjb.global("TextDecoder").new(.{}));
    }

    /// Creates a `TextDecoder` for `encoding`. Returns `null` if the host
    /// rejects `encoding` (uses `webapi.js.tryConstruct`).
    /// Caller must `.release()` the returned wrapper when non-null.
    pub fn tryInit(encoding: []const u8) ?TextDecoder {
        const args = Array.init();
        defer args.release();
        args.pushString(encoding);
        const h = js.tryConstruct(
            zjb.global("TextDecoder"),
            args,
        ) orelse return null;
        return fromHandle(h);
    }

    /// Wraps a non-null JavaScript `TextDecoder` handle.
    pub fn fromHandle(handle: webapi.Handle) TextDecoder {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: TextDecoder) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: TextDecoder) void {
        self.handle.release();
    }

    /// Decodes a `Uint8Array`/`ArrayBufferView` handle into a JS string handle.
    pub fn decode(self: TextDecoder, handle: webapi.Handle) webapi.Handle {
        std.debug.assert(!self.handle.isNull());
        return self.handle.call("decode", .{handle}, webapi.Handle);
    }

    /// Decodes raw bytes into a newly allocated UTF-8 slice.
    pub fn decodeBytesAlloc(
        self: TextDecoder,
        allocator: std.mem.Allocator,
        bytes: []const u8,
    ) ![]u8 {
        std.debug.assert(!self.handle.isNull());
        const u8a = webapi.Uint8Array.fromBytes(bytes);
        defer u8a.release();
        const s_h = self.decode(u8a.handle);
        defer s_h.release();
        return try String.readHandleAlloc(allocator, s_h);
    }
};

// Public functions

/// Encodes a JavaScript string handle into a `Uint8Array` handle using
/// `TextEncoder.encode`. Does not release the original string handle.
pub fn encode(handle: webapi.Handle) webapi.Handle {
    initCodec();
    return _codec.?.encoder.call("encode", .{handle}, webapi.Handle);
}

/// Decodes a JavaScript `Uint8Array` handle into a string handle using
/// `TextDecoder.decode`. Does not release the original array handle.
pub fn decode(handle: webapi.Handle) webapi.Handle {
    initCodec();
    return _codec.?.decoder.call("decode", .{handle}, webapi.Handle);
}

/// Decodes a `Uint8Array` handle with `encoding`, falling back to UTF-8 if the
/// host does not recognize `encoding`.
pub fn decodeWithEncoding(
    handle: webapi.Handle,
    encoding: []const u8,
) webapi.Handle {
    if (TextDecoder.tryInit(encoding)) |dec| {
        defer dec.release();
        return dec.decode(handle);
    }
    return decode(handle);
}

/// Decodes raw `bytes` using `encoding` (falling back to UTF-8 if unsupported)
/// into an allocated UTF-8 slice.
pub fn decodeWithEncodingAlloc(
    allocator: std.mem.Allocator,
    bytes: []const u8,
    encoding: []const u8,
) ![]u8 {
    if (TextDecoder.tryInit(encoding)) |dec| {
        defer dec.release();
        return try dec.decodeBytesAlloc(allocator, bytes);
    }
    const u8a = webapi.Uint8Array.fromBytes(bytes);
    defer u8a.release();
    const s_h = decode(u8a.handle);
    defer s_h.release();
    return try String.readHandleAlloc(allocator, s_h);
}

// Private declarations
var _codec: ?struct {
    encoder: webapi.Handle,
    decoder: webapi.Handle,
} = null;

/// Initializes cached singleton instances of JavaScript `TextEncoder` and
/// `TextDecoder` on first use for zero-overhead string conversion.
fn initCodec() void {
    if (_codec == null) {
        _codec = .{
            .encoder = zjb.global("TextEncoder").new(.{}),
            .decoder = zjb.global("TextDecoder").new(.{}),
        };
    }
}
