const std = @import("std");
const webapi = @import("webapi.zig");
const zjb = webapi.zjb;
const Array = webapi.Array;
const String = webapi.String;
const js = webapi.js;

/// Reusable wrapper around the standard `TextDecoder` API supporting any
/// WHATWG/ICU encoding label supported by the host runtime.
/// https://developer.mozilla.org/en-US/docs/Web/API/TextDecoder
pub const TextDecoder = struct {
    handle: zjb.Handle,

    /// Creates a UTF-8 `TextDecoder`. Caller must `.release()`.
    pub fn initUtf8() TextDecoder {
        return .{ .handle = zjb.global("TextDecoder").new(.{}) };
    }

    /// Creates a `TextDecoder` for `encoding`. Returns `null` if the host
    /// rejects `encoding` (uses `webapi.js.tryConstruct`). Caller must `.release()`.
    pub fn tryInit(encoding: []const u8) ?TextDecoder {
        const args = Array.init();
        defer args.release();
        args.pushString(encoding);
        const h = js.tryConstruct(zjb.global("TextDecoder"), args) orelse return null;
        return .{ .handle = h };
    }

    /// Decodes a `Uint8Array`/`ArrayBufferView` handle into a JS string handle.
    pub fn decode(self: TextDecoder, handle: zjb.Handle) zjb.Handle {
        return self.handle.call("decode", .{handle}, zjb.Handle);
    }

    /// Decodes raw bytes into a newly allocated UTF-8 slice.
    pub fn decodeBytesAlloc(
        self: TextDecoder,
        allocator: std.mem.Allocator,
        bytes: []const u8,
    ) ![]u8 {
        const u8a = webapi.Uint8Array.fromBytes(bytes);
        defer u8a.release();
        const s_h = self.decode(u8a.handle);
        defer s_h.release();
        return try String.readHandleAlloc(allocator, s_h);
    }

    pub fn release(self: TextDecoder) void {
        self.handle.release();
    }
};

var _codec: ?struct {
    encoder: zjb.Handle,
    decoder: zjb.Handle,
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

/// Encodes a JavaScript string handle into a `Uint8Array` handle using
/// `TextEncoder.encode`. Does not release the original string handle.
pub fn encode(handle: zjb.Handle) zjb.Handle {
    initCodec();
    return _codec.?.encoder.call("encode", .{handle}, zjb.Handle);
}

/// Decodes a JavaScript `Uint8Array` handle into a string handle using
/// `TextDecoder.decode`. Does not release the original array handle.
pub fn decode(handle: zjb.Handle) zjb.Handle {
    initCodec();
    return _codec.?.decoder.call("decode", .{handle}, zjb.Handle);
}

/// Decodes a `Uint8Array` handle with `encoding`, falling back to UTF-8 if the
/// host does not recognize `encoding`.
pub fn decodeWithEncoding(handle: zjb.Handle, encoding: []const u8) zjb.Handle {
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
