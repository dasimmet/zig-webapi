//! Type-safe handle-based access to JavaScript from Zig WebAssembly cores.
//!
//! `webapi` builds on `zig-javascript-bridge` (`zjb`) to expose browser Web
//! APIs and a pure-Zig WASI runtime to `wasm32-freestanding` and
//! `wasm64-freestanding` cores. JavaScript objects are referenced via integer
//! handles (`zjb.Handle` for dynamic objects released with `.release()`, and
//! `zjb.ConstHandle` for memoized constants/globals) wrapped in type-safe Zig
//! structs.
//!
//! Includes zero-allocation string extraction, compile-time tag name
//! resolution, cryptographically secure pseudo-random number generator
//! initialization via Web Crypto, singleton TextEncoder/TextDecoder caches,
//! and context-bound callback wrappers (`boundFunction`, `boundEventListener`)
//! allowing asynchronous JavaScript callbacks and DOM event listeners to
//! dispatch directly to Zig struct pointers without global singleton
//! variables.

const std = @import("std");
const builtin = @import("builtin");
const is_wasm = builtin.target.cpu.arch.isWasm();

pub const zjb = if (is_wasm) @import("zjb") else @import("testing/zjb.zig");

const JsPtrInt = @Int(.signed, @bitSizeOf(usize));

pub const Array = @import("Array.zig");
pub const BroadcastChannel = @import("BroadcastChannel.zig");
pub const Blob = @import("Blob.zig");
const callback = @import("callback.zig");
pub const CanvasRenderingContext2D = @import("CanvasRenderingContext2D.zig");
pub const codec = @import("codec.zig");
pub const CompressionStream = @import("CompressionStream.zig");
pub const console = @import("console.zig");
pub const Crypto = @import("Crypto.zig");
pub const Date = @import("Date.zig");
pub const DecompressionStream = @import("DecompressionStream.zig");
pub const dom = @import("dom.zig");
pub const download = @import("download.zig");
pub const Event = @import("Event.zig");
pub const Fetch = @import("Fetch.zig");
pub const File = @import("File.zig");
pub const Image = @import("Image.zig");
pub const IndexedDb = @import("IndexedDb.zig");
pub const js = @import("js.zig");
pub const MediaDeviceInfo = MediaStream.MediaDeviceInfo;
pub const MediaDevices = MediaStream.MediaDevices;
pub const MediaStream = @import("MediaStream.zig");
pub const MediaStreamTrack = MediaStream.MediaStreamTrack;
pub const Object = @import("Object.zig");
pub const Promise = @import("Promise.zig");
pub const RegExp = @import("RegExp.zig");
pub const String = @import("String.zig");
pub const testing = @import("testing.zig");
pub const Uint8Array = @import("Uint8Array.zig");
pub const URL = @import("URL.zig");
pub const Wasi = @import("Wasi.zig");
pub const WebAssembly = @import("WebAssembly.zig");
pub const WebAudio = @import("WebAudio.zig");
pub const WebDAV = @import("WebDAV.zig");
pub const WebGL = @import("WebGL.zig");
pub const WebGPU = @import("WebGPU.zig");
pub const WebRTC = @import("WebRTC.zig");
pub const WebSocket = @import("WebSocket.zig");
pub const Worker = @import("Worker.zig");

pub const fetch = Fetch.fetch;
pub const panic = zjb.panic;
pub const setTimeout = js.setTimeout;
pub const clearTimeout = js.clearTimeout;
pub const setInterval = js.setInterval;
pub const clearInterval = js.clearInterval;

/// Retrieves cryptographically random 64-bit entropy from
/// `window.crypto.getRandomValues` and initializes a `std.Random.DefaultPrng`
/// with it.
pub fn PseudoRandomNumberGenerator() std.Random.DefaultPrng {
    var rng = std.Random.DefaultPrng.init(123456789);
    const useed = Crypto.global().random(u64);

    std.log.debug("PseudoRandomNumberGenerator() Seed: {d}", .{useed});
    rng.seed(useed);
    return rng;
}

/// Returns a compile-time `zjb.ConstHandle` representing the string name of an
/// enum value, active union tag, or error name.
pub fn constTagName(arg: anytype) zjb.ConstHandle {
    const info = @typeInfo(@TypeOf(arg));
    switch (info) {
        .@"enum" => |en| {
            inline for (en.field_names, en.field_values) |name, val| {
                const s = zjb.constString(name);
                if (@backingInt(arg) == val) return s;
            }
        },
        .@"union" => {
            return constTagName(std.meta.activeTag(arg));
        },
        .error_set => |es| {
            if (es.error_names) |names| {
                inline for (names) |name| {
                    const s = zjb.constString(name);
                    if (std.mem.eql(u8, @errorName(arg), name)) return s;
                }
            }
        },
        else => @compileError(
            "expected enum, union or error union, got: " ++ @tagName(info),
        ),
    }
    unreachable;
}

/// Retrieves the current `window.location.href` into a newly allocated UTF-8
/// slice owned by the caller.
pub fn getUri(allocator: std.mem.Allocator) ![]u8 {
    const location = zjb.global("window").get("location", zjb.Handle);
    defer location.release();

    const href = location.get("href", zjb.Handle);
    defer href.release();

    return try String.readHandleAlloc(allocator, href);
}

/// Creates a JavaScript callback function bound to a specific context pointer
/// `ctx`. When called from JavaScript, the shared callback dispatcher invokes
/// an internal per-type trampoline that unpacks `ctx` and calls `f`, releasing
/// the payload handle automatically.
pub fn boundFunction(
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, zjb.Handle) void,
) zjb.Handle {
    return callback.bindCallback(Context, false, ctx, f);
}

/// Like boundFunction but caller owns the Handle parameter.
pub fn boundFunctionOwned(
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, zjb.Handle) void,
) zjb.Handle {
    return callback.bindCallback(Context, true, ctx, f);
}

/// Attaches a DOM event listener for `event_name` onto JS object `h`,
/// bound to context pointer `ctx`. Unpacks `ctx` and invokes `f` when
/// triggered, releasing the event handle automatically.
pub fn boundEventListener(
    Context: type,
    comptime event_name: []const u8,
    h: anytype,
    comptime f: *const fn (*Context, zjb.Handle) void,
    ctx: *Context,
) void {
    callback.attachBoundListener(Context, false, event_name, h, f, ctx);
}

/// Like boundEventListener but wraps the callback into a function converting
/// the handle to a `ReturnType`.
pub fn boundEventListenerTyped(
    Context: type,
    ReturnType: type,
    comptime event_name: []const u8,
    h: anytype,
    comptime f: *const fn (*Context, ReturnType) void,
    ctx: *Context,
) void {
    callback.attachTypedListener(
        Context,
        ReturnType,
        false,
        event_name,
        h,
        f,
        ctx,
    );
}

/// Like boundEventListener but caller owns the Handle parameter.
pub fn boundEventListenerOwned(
    Context: type,
    comptime event_name: []const u8,
    h: anytype,
    comptime f: *const fn (*Context, zjb.Handle) void,
    ctx: *Context,
) void {
    callback.attachBoundListener(Context, true, event_name, h, f, ctx);
}

/// Like `boundEventListenerTyped` but caller owns the event handle inside
/// `ReturnType` and must release it (e.g. via `ev.handle.release()`).
pub fn boundEventListenerTypedOwned(
    Context: type,
    ReturnType: type,
    comptime event_name: []const u8,
    h: anytype,
    comptime f: *const fn (*Context, ReturnType) void,
    ctx: *Context,
) void {
    callback.attachTypedListener(
        Context,
        ReturnType,
        true,
        event_name,
        h,
        f,
        ctx,
    );
}

test {
    _ = testing;
}
