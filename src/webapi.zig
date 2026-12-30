//! Type-safe handle-based access to JavaScript from Zig WebAssembly cores.
//!
//! `webapi` builds on `zig-javascript-bridge` (`zjb`) to expose browser Web
//! APIs and a pure-Zig WASI runtime to `wasm32-freestanding` and
//! `wasm64-freestanding` cores. JavaScript objects are referenced via integer
//! handles (`Handle` for dynamic objects released with `.release()`, and
//! `zjb.ConstHandle` for memoized constants/globals) wrapped in type-safe Zig
//! structs.
//!
//! ## Naming Conventions
//!
//! - **Casing**: Types, handle-wrapper modules, and `type`-returning functions
//!   (`Event.EventFor`, `Promise.Typed`, `IndexedDb.OpenOptions`) use
//!   `PascalCase` (preserving Web IDL acronyms such as `URL`, `DOMRect`,
//!   `WebGL`, `WebGPU`, `WebRTC`). Stateless namespace modules (`dom`, `codec`,
//!   `console`, `download`, `js`, `testing`) and value-returning functions or
//!   methods (`pseudoRandomNumberGenerator`, `getElementById`) use `camelCase`.
//!   Struct fields, variables, and parameters use `snake_case`.
//! - **Handle lifecycle**: Handle-backed wrappers expose `handle: Handle`,
//!   `pub const @"null"`, `fromHandle(handle)` (asserting non-null),
//!   `isNull(self) bool`, and `release(self) void` (by value). Constructors
//!   (`init*`, `fromBytes`, `fromText`, `fromCanvas`, `fromNavigator`) return
//!   owned handles; upcast views (`asEvent`, `asElement`, `asBlob`, `asMedia`)
//!   borrow the same handle without duplicating ownership; Zig options and
//!   descriptor structs serialize to JS dictionaries via `toHandle(self)`.
//! - **`~Owned` callbacks**: Callback helpers (`boundFunction`,
//!   `boundEventListener*`, `addEventListener`, `Promise.thenFn`,
//!   `LaunchQueue.setConsumer`, `Geolocation.getCurrentPosition`, etc.) pass
//!   borrowed handle views by default and release them automatically when the
//!   callback returns. Their `~Owned` counterparts (`boundFunctionOwned`,
//!   `addEventListenerOwned`, `thenFnOwned`, `setConsumerOwned`, etc.) transfer
//!   handle ownership to the callback, which must call `.release()` when done.
//! - **`try~` exception-safe calls vs. `!T` error unions**: Direct `zjb` calls
//!   and `init*` constructors do not catch JS exceptions. Functions prefixed
//!   with `try` (`js.tryCall`, `js.tryConstruct`, `tryInit`, `tryInitPattern`,
//!   `tryInitWithOptions`) catch JS exceptions across the WASM boundary and
//!   return `?T` (`null` on exception) or `js.TryResult`. Functions returning
//!   Zig error unions (`!T`) omit the `try` prefix and are called with Zig's
//!   `try` keyword.
//! - **String & serialization outputs (`(buf)`, `~Alloc`, `~Writer`)**:
//!   Un-suffixed buffer readers (`read(buf)`, `url(buf)`) write into a
//!   caller-supplied `[]u8` slice with zero allocations; `~Alloc` variants
//!   allocate an owned `[]u8` slice; `~Writer` variants (`readWriter`,
//!   `readHandleWriter`, `getValueWriter`, `dataWriter`, `stringifyWriter`)
//!   stream into any `*std.Io.Writer` (pair with `std.Io.Writer.Allocating` for
//!   reusable growable buffers).
//! - **`~Handle` & lengths**: `~Handle` marks raw `Handle` overloads
//!   (`readHandle*`, `decodeHandle`, `testHandle`, `execHandle`, `sendHandle`,
//!   `setTimeoutHandle`). Sequence and list wrappers use `len()` (`usize`),
//!   byte-capacity and `Set`-like `.size` properties use `size()`, and UTF-16
//!   code-unit counts (`String.length`, `CompilationMessage.length`) use
//!   `length()`.

// Imports
const std = @import("std");
const builtin = @import("builtin");
const callback = @import("callback.zig");
const is_wasm = builtin.target.cpu.arch.isWasm();

/// Underlying JavaScript bridge (`@import("zjb")` on WASM targets, in-memory
/// leak-checked mock on host test targets).
pub const zjb = if (is_wasm) @import("zjb") else @import("testing/zjb.zig");

pub const Handle = zjb.Handle;

/// JavaScript `Array` wrapper.
pub const Array = @import("Array.zig");
/// Re-exported `BigInt64Array` wrapper.
pub const BigInt64Array = TypedArray.BigInt64Array;
/// Re-exported `BigUint64Array` wrapper.
pub const BigUint64Array = TypedArray.BigUint64Array;
/// Binary large object (`Blob`) wrapper.
pub const Blob = @import("Blob.zig");
/// Cross-tab / worker `BroadcastChannel` wrapper.
pub const BroadcastChannel = @import("BroadcastChannel.zig");
/// HTML5 2D `<canvas>` rendering context wrapper.
pub const CanvasRenderingContext2D = @import("CanvasRenderingContext2D.zig");
/// Cached `TextEncoder` / `TextDecoder` helpers and multi-encoding decoder.
pub const codec = @import("codec.zig");
/// Compression Streams API `CompressionStream` wrapper.
pub const CompressionStream = @import("CompressionStream.zig");
/// Browser `console` logging helpers and `std.Options.logFn` adapter.
pub const console = @import("console.zig");
/// Web Crypto API (`crypto`, `SubtleCrypto`, `CryptoKey`) wrapper.
pub const Crypto = @import("Crypto.zig");
/// JavaScript `Date` built-in wrapper.
pub const Date = @import("Date.zig");
/// Compression Streams API `DecompressionStream` and stream wrappers.
pub const DecompressionStream = @import("DecompressionStream.zig");
/// Typed DOM Web API wrappers and `document()` / `window()` entry points.
pub const dom = @import("dom.zig");
/// Browser file download helper from raw byte slices.
pub const download = @import("download.zig");
/// Base DOM `Event` wrapper, typed subclasses, and `EventFor(name)`.
pub const Event = @import("Event.zig");
/// Browser Fetch API (`fetch`, `Headers`, `RequestInit`, `Response`).
pub const Fetch = @import("Fetch.zig");
/// `File`, `File.List`, and `File.Iterator` wrappers.
pub const File = @import("File.zig");
/// Re-exported `Float32Array` wrapper.
pub const Float32Array = TypedArray.Float32Array;
/// Re-exported `Float64Array` wrapper.
pub const Float64Array = TypedArray.Float64Array;
/// `Image` (`HTMLImageElement`) wrapper.
pub const Image = @import("Image.zig");
/// Asynchronous `IndexedDB` wrapper.
pub const IndexedDb = @import("IndexedDb.zig");
/// Re-exported `Int16Array` wrapper.
pub const Int16Array = TypedArray.Int16Array;
/// Re-exported `Int32Array` wrapper.
pub const Int32Array = TypedArray.Int32Array;
/// Re-exported `Int8Array` wrapper.
pub const Int8Array = TypedArray.Int8Array;
/// Core ECMAScript coercion, cross-runtime timers, `atob`/`btoa`, and
/// `tryCall`/`tryConstruct`.
pub const js = @import("js.zig");
/// ECMAScript `JSON` (`parse` / `stringify`) namespace.
pub const JSON = @import("JSON.zig");
/// JavaScript `Map` collection wrapper.
pub const Map = @import("Map.zig");
/// ECMAScript `Math` global namespace.
pub const Math = @import("Math.zig");
/// Re-exported `MediaDeviceInfo` wrapper.
pub const MediaDeviceInfo = MediaStream.MediaDeviceInfo;
/// Re-exported `MediaDevices` (`navigator.mediaDevices`) wrapper.
pub const MediaDevices = MediaStream.MediaDevices;
/// Audio/video `MediaStream` capture wrapper.
pub const MediaStream = @import("MediaStream.zig");
/// Re-exported `MediaStreamTrack` wrapper.
pub const MediaStreamTrack = MediaStream.MediaStreamTrack;
/// Plain JavaScript `Object` wrapper.
pub const Object = @import("Object.zig");
/// JavaScript `Promise` and `Promise.Typed(T)` wrappers.
pub const Promise = @import("Promise.zig");
/// JavaScript `Proxy` and `Proxy.revocable` wrappers.
pub const Proxy = @import("Proxy.zig");
/// JavaScript `RegExp` and `RegExp.Match` wrappers.
pub const RegExp = @import("RegExp.zig");
/// JavaScript `Set` collection wrapper.
pub const Set = @import("Set.zig");
/// JavaScript `String` wrapper and UTF-8 handle extraction helpers.
pub const String = @import("String.zig");
/// Host-side unit tests and `zjb` mock suite.
pub const testing = @import("testing.zig");
/// Generic and concrete JavaScript `TypedArray` wrappers.
pub const TypedArray = @import("TypedArray.zig");
/// Re-exported `Uint16Array` wrapper.
pub const Uint16Array = TypedArray.Uint16Array;
/// Re-exported `Uint32Array` wrapper.
pub const Uint32Array = TypedArray.Uint32Array;
/// JavaScript `Uint8Array` wrapper and `ArrayBuffer` byte-transfer helpers.
pub const Uint8Array = @import("Uint8Array.zig");
/// Re-exported `Uint8ClampedArray` wrapper.
pub const Uint8ClampedArray = TypedArray.Uint8ClampedArray;
/// `URL` and `URLSearchParams` wrappers.
pub const URL = @import("URL.zig");
/// Pure-Zig WASI Snapshot Preview 1 runtime.
pub const Wasi = @import("Wasi.zig");
/// Browser `WebAssembly` and JSPI wrapper.
pub const WebAssembly = @import("WebAssembly.zig");
/// Web Audio API (`AudioContext`, `AudioBuffer`, `AnalyserNode`) wrapper.
pub const WebAudio = @import("WebAudio.zig");
/// Generic RFC 4918 `WebDAV` client utilities.
pub const WebDAV = @import("WebDAV.zig");
/// WebGL / WebGL2 rendering context wrapper.
pub const WebGL = @import("WebGL.zig");
/// WebGPU (`navigator.gpu`) wrapper.
pub const WebGPU = @import("WebGPU.zig");
/// WebRTC (`RTCPeerConnection`, `RTCDataChannel`) wrappers.
pub const WebRTC = @import("WebRTC.zig");
/// Browser `WebSocket` client wrapper.
pub const WebSocket = @import("WebSocket.zig");
/// Web Workers (`Worker`, `SharedWorker`, `MessagePort`) wrappers.
pub const Worker = @import("Worker.zig");

/// Convenience alias for `Fetch.fetch`.
pub const fetch = Fetch.fetch;
/// WASM panic handler forwarding messages to `console.error` via `zjb.panic`.
pub const panic = zjb.panic;
/// Convenience alias for `js.setTimeout`.
pub const setTimeout = js.setTimeout;
/// Convenience alias for `js.clearTimeout`.
pub const clearTimeout = js.clearTimeout;
/// Convenience alias for `js.setInterval`.
pub const setInterval = js.setInterval;
/// Convenience alias for `js.clearInterval`.
pub const clearInterval = js.clearInterval;
/// Convenience alias for `js.atob`.
pub const atob = js.atob;
/// Convenience alias for `js.btoa`.
pub const btoa = js.btoa;

// Public functions

/// Retrieves cryptographically random 64-bit entropy from
/// `window.crypto.getRandomValues` and initializes a `std.Random.DefaultPrng`
/// with it.
pub fn pseudoRandomNumberGenerator() std.Random.DefaultPrng {
    var rng = std.Random.DefaultPrng.init(123456789);
    const useed = Crypto.global().random(u64);

    std.log.debug("pseudoRandomNumberGenerator() Seed: {d}", .{useed});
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
    const location = zjb.global("window").get("location", Handle);
    defer location.release();

    const href = location.get("href", Handle);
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
    comptime f: *const fn (*Context, Handle) void,
) Handle {
    return callback.bindCallback(Context, false, ctx, f);
}

/// Like `boundFunction`, but transfers ownership of the `Handle` payload to
/// `f`, which must call `.release()` on it when no longer needed.
pub fn boundFunctionOwned(
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, Handle) void,
) Handle {
    return callback.bindCallback(Context, true, ctx, f);
}

/// Attaches a DOM event listener for `event_name` onto JS object `h`,
/// bound to context pointer `ctx`. Unpacks `ctx` and invokes `f` when
/// triggered, releasing the event handle automatically.
pub fn boundEventListener(
    comptime Context: type,
    comptime event_name: []const u8,
    h: anytype,
    comptime f: *const fn (*Context, Handle) void,
    ctx: *Context,
) void {
    callback.attachBoundListener(Context, false, event_name, h, f, ctx);
}

/// Like `boundEventListener`, but wraps the callback to convert the event
/// handle into `ReturnType` via `ReturnType.fromHandle`. The underlying event
/// handle is released automatically when `f` returns.
pub fn boundEventListenerTyped(
    comptime Context: type,
    comptime ReturnType: type,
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

/// Like `boundEventListener`, but transfers ownership of the `Handle`
/// event argument to `f`, which must call `.release()` when done.
pub fn boundEventListenerOwned(
    comptime Context: type,
    comptime event_name: []const u8,
    h: anytype,
    comptime f: *const fn (*Context, Handle) void,
    ctx: *Context,
) void {
    callback.attachBoundListener(Context, true, event_name, h, f, ctx);
}

/// Like `boundEventListenerTyped`, but transfers ownership of the event handle
/// inside `ReturnType` to `f`, which must release it (e.g. via `ev.release()`).
pub fn boundEventListenerTypedOwned(
    comptime Context: type,
    comptime ReturnType: type,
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

/// Like `boundEventListener`, returning the owned JS listener handle for later
/// removal with `removeEventListener`. Caller must `.release()` it when done.
pub fn boundEventListenerHandle(
    comptime Context: type,
    comptime event_name: []const u8,
    h: anytype,
    comptime f: *const fn (*Context, zjb.Handle) void,
    ctx: *Context,
) zjb.Handle {
    return callback.attachBoundListenerHandle(
        Context,
        false,
        event_name,
        h,
        f,
        ctx,
    );
}

/// Like `boundEventListenerOwned`, returning the owned JS listener handle for
/// later removal with `removeEventListener`. Caller must `.release()` it.
pub fn boundEventListenerOwnedHandle(
    comptime Context: type,
    comptime event_name: []const u8,
    h: anytype,
    comptime f: *const fn (*Context, zjb.Handle) void,
    ctx: *Context,
) zjb.Handle {
    return callback.attachBoundListenerHandle(
        Context,
        true,
        event_name,
        h,
        f,
        ctx,
    );
}

/// Like `boundEventListenerTyped`, returning the owned JS listener handle for
/// later removal with `removeEventListener`. Caller must `.release()` it.
pub fn boundEventListenerTypedHandle(
    comptime Context: type,
    comptime ReturnType: type,
    comptime event_name: []const u8,
    h: anytype,
    comptime f: *const fn (*Context, ReturnType) void,
    ctx: *Context,
) zjb.Handle {
    return callback.attachTypedListenerHandle(
        Context,
        ReturnType,
        false,
        event_name,
        h,
        f,
        ctx,
    );
}

/// Like `boundEventListenerTypedOwned`, returning the owned JS listener handle
/// for later removal with `removeEventListener`. Caller must `.release()` it.
pub fn boundEventListenerTypedOwnedHandle(
    comptime Context: type,
    comptime ReturnType: type,
    comptime event_name: []const u8,
    h: anytype,
    comptime f: *const fn (*Context, ReturnType) void,
    ctx: *Context,
) zjb.Handle {
    return callback.attachTypedListenerHandle(
        Context,
        ReturnType,
        true,
        event_name,
        h,
        f,
        ctx,
    );
}

/// Unregisters a listener handle previously attached to `h` via
/// `addEventListener*Removable` or `boundEventListener*Handle`.
/// Does not release `listener_h`.
/// https://developer.mozilla.org/en-US/docs/Web/API/EventTarget/removeEventListener
pub fn removeEventListener(
    comptime event_name: []const u8,
    h: anytype,
    listener_h: zjb.Handle,
) void {
    callback.detachListener(event_name, h, listener_h);
}

test {
    _ = testing;
}
