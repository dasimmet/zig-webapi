//! Core ECMAScript coercion, cross-runtime timer, and exception-safe call
//! helpers that work in browsers, Web Workers, and Node.js.

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const Array = webapi.Array;
const String = webapi.String;
const zjb = webapi.zjb;

// Types
/// Result returned by `tryCall`. Always call `.release()` when done.
pub const TryResult = struct {
    handle: webapi.Handle,
    pub const @"null": TryResult = .{ .handle = .null };

    /// Wraps a non-null JS `TryResult` object handle.
    pub fn fromHandle(handle: webapi.Handle) TryResult {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: TryResult) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS result handle.
    pub fn release(self: TryResult) void {
        self.handle.release();
    }

    /// Returns `true` if the invoked function returned without throwing.
    pub fn ok(self: TryResult) bool {
        if (self.handle.isNull()) return false;
        return self.handle.get("ok", bool);
    }

    /// Returns the return value handle on success. Caller owns the returned
    /// handle and must release it when non-null.
    pub fn value(self: TryResult) webapi.Handle {
        if (self.handle.isNull()) return .null;
        return self.handle.get("value", webapi.Handle);
    }

    /// Returns the formatted error message on failure, or `null` on success.
    pub fn errorAlloc(self: TryResult, allocator: std.mem.Allocator) !?[]u8 {
        if (self.handle.isNull()) return null;
        const err_h = self.handle.get("error", webapi.Handle);
        if (err_h.isNull()) {
            err_h.release();
            return null;
        }
        defer err_h.release();
        return try String.readHandleAlloc(allocator, err_h);
    }
};

// Public functions
/// Coerces a JavaScript handle to a Zig `bool` via `Boolean(value)`.
pub fn toBool(handle: webapi.Handle) bool {
    return zjb.global("Boolean").call(
        "call",
        .{ webapi.Handle.null, handle },
        bool,
    );
}

/// Returns a boxed/primitive JavaScript boolean handle via `Boolean(value)`.
/// Caller must `.release()` the returned handle.
pub fn boolHandle(val: bool) webapi.Handle {
    return zjb.global("Boolean").call(
        "call",
        .{ webapi.Handle.null, val },
        webapi.Handle,
    );
}

/// Coerces a JavaScript handle to numeric type `T` via `Number(value)`.
pub fn toNumber(comptime T: type, handle: webapi.Handle) T {
    return zjb.global("Number").call("call", .{ webapi.Handle.null, handle }, T);
}

/// Registers a host-provided `tryCall(fn, thisArg, argsArray)` helper
/// returning `{ ok: boolean, value?: any, error?: string }`. Use this under
/// strict CSPs (without `'unsafe-eval'`) to avoid falling back to
/// `new Function`. Takes ownership of nothing; caller manages `helper`'s
/// lifetime (or passes a persistent handle).
pub fn registerTryCall(helper: webapi.Handle) void {
    registered_try_call = helper;
}

/// Registers a host-provided `tryConstruct(Ctor, argsArray)` helper returning
/// the constructed instance or `null` on exception. Use this under strict CSPs
/// (without `'unsafe-eval'`) to avoid falling back to `new Function`.
pub fn registerTryConstruct(helper: webapi.Handle) void {
    registered_try_construct = helper;
}

/// Invokes `fn_handle.apply(this_arg, args)` catching JS exceptions.
/// Uses the helper registered via `registerTryCall` when set, otherwise
/// creates a `Function` wrapper on demand (requires `'unsafe-eval'` under CSP).
pub fn tryCall(
    fn_handle: webapi.Handle,
    this_arg: webapi.Handle,
    args: Array,
) TryResult {
    const helper = getTryCallHelper();
    if (helper.isNull()) return .null;
    const res = helper.call(
        "call",
        .{ webapi.Handle.null, fn_handle, this_arg, args.handle },
        webapi.Handle,
    );
    if (res.isNull()) return .null;
    return TryResult.fromHandle(res);
}

/// Invokes `Reflect.construct(ctor, args)` catching JS exceptions and
/// returning `null` if construction throws.
/// Uses the helper registered via `registerTryConstruct` when set, otherwise
/// creates a `Function` wrapper on demand (requires `'unsafe-eval'` under CSP).
pub fn tryConstruct(
    ctor: zjb.ConstHandle,
    args: Array,
) ?webapi.Handle {
    const helper = getTryConstructHelper();
    if (helper.isNull()) return null;
    const h = helper.call(
        "call",
        .{ webapi.Handle.null, ctor, args.handle },
        webapi.Handle,
    );
    if (h.isNull()) {
        h.release();
        return null;
    }
    return h;
}

/// Releases any lazily created internal `Function` helpers and clears
/// registered helpers.
pub fn clearHelpers() void {
    registered_try_call = .null;
    registered_try_construct = .null;
    if (!lazy_try_call.isNull()) {
        lazy_try_call.release();
        lazy_try_call = .null;
    }
    if (!lazy_try_construct.isNull()) {
        lazy_try_construct.release();
        lazy_try_construct = .null;
    }
}

/// Schedules a one-shot timer on `globalThis.setTimeout`.
/// Works in browsers, Web Workers, and Node.js without requiring `window`.
pub fn setTimeout(callback_handle: webapi.Handle, delay_ms: i32) i32 {
    std.debug.assert(!callback_handle.isNull());
    std.debug.assert(delay_ms >= 0);
    return zjb.ConstHandle.global.call(
        "setTimeout",
        .{ callback_handle, delay_ms },
        i32,
    );
}

/// Cancels a timer previously created with `setTimeout`.
pub fn clearTimeout(timeout_id: i32) void {
    zjb.ConstHandle.global.call("clearTimeout", .{timeout_id}, void);
}

/// Schedules a one-shot timer on `globalThis.setTimeout`, returning the raw
/// handle (supports both browser numeric IDs and Node.js `Timeout` objects).
/// Caller must `.release()` the returned handle.
pub fn setTimeoutHandle(callback_handle: webapi.Handle, delay_ms: f64) webapi.Handle {
    std.debug.assert(!callback_handle.isNull());
    std.debug.assert(delay_ms >= 0);
    return zjb.ConstHandle.global.call(
        "setTimeout",
        .{ callback_handle, delay_ms },
        webapi.Handle,
    );
}

/// Cancels a timer returned by `setTimeoutHandle`.
pub fn clearTimeoutHandle(timer: webapi.Handle) void {
    if (timer.isNull()) return;
    zjb.ConstHandle.global.call("clearTimeout", .{timer}, void);
}

/// Schedules a recurring interval on `globalThis.setInterval`.
/// Works in browsers, Web Workers, and Node.js without requiring `window`.
pub fn setInterval(callback_handle: webapi.Handle, interval_ms: i32) i32 {
    std.debug.assert(!callback_handle.isNull());
    std.debug.assert(interval_ms >= 0);
    return zjb.ConstHandle.global.call(
        "setInterval",
        .{ callback_handle, interval_ms },
        i32,
    );
}

/// Cancels an interval timer previously created with `setInterval`.
pub fn clearInterval(interval_id: i32) void {
    zjb.ConstHandle.global.call("clearInterval", .{interval_id}, void);
}

/// Decodes a Base64 string via `globalThis.atob` into a JS binary string
/// handle. Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/atob
pub fn atobHandle(encoded: []const u8) webapi.Handle {
    const s = zjb.string(encoded);
    defer s.release();
    return zjb.ConstHandle.global.call("atob", .{s}, webapi.Handle);
}

/// Decodes a Base64 string via `globalThis.atob` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/atob
pub fn atob(encoded: []const u8, buf: []u8) []u8 {
    std.debug.assert(buf.len > 0);
    const res = atobHandle(encoded);
    defer res.release();
    if (res.isNull()) return "";
    return String.readHandle(res, buf);
}

/// Decodes a Base64 string via `globalThis.atob` into an allocated slice.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/atob
pub fn atobAlloc(allocator: std.mem.Allocator, encoded: []const u8) ![]u8 {
    const res = atobHandle(encoded);
    defer res.release();
    if (res.isNull()) return error.NullHandle;
    return String.readHandleAlloc(allocator, res);
}

/// Decodes a Base64 string via `globalThis.atob` into `writer`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/atob
pub fn atobWriter(
    encoded: []const u8,
    writer: *std.Io.Writer,
) std.Io.Writer.Error!void {
    const res = atobHandle(encoded);
    defer res.release();
    if (res.isNull()) return;
    try String.readHandleWriter(res, writer);
}

/// Encodes a Latin-1 binary string via `globalThis.btoa` into a JS Base64
/// string handle. Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/btoa
pub fn btoaHandle(binary: []const u8) webapi.Handle {
    const s = zjb.string(binary);
    defer s.release();
    return zjb.ConstHandle.global.call("btoa", .{s}, webapi.Handle);
}

/// Encodes a Latin-1 binary string via `globalThis.btoa` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/btoa
pub fn btoa(binary: []const u8, buf: []u8) []u8 {
    std.debug.assert(buf.len > 0);
    const res = btoaHandle(binary);
    defer res.release();
    if (res.isNull()) return "";
    return String.readHandle(res, buf);
}

/// Encodes a Latin-1 binary string via `globalThis.btoa` into an allocated
/// slice.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/btoa
pub fn btoaAlloc(allocator: std.mem.Allocator, binary: []const u8) ![]u8 {
    const res = btoaHandle(binary);
    defer res.release();
    if (res.isNull()) return error.NullHandle;
    return String.readHandleAlloc(allocator, res);
}

/// Encodes a Latin-1 binary string via `globalThis.btoa` into `writer`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window/btoa
pub fn btoaWriter(
    binary: []const u8,
    writer: *std.Io.Writer,
) std.Io.Writer.Error!void {
    const res = btoaHandle(binary);
    defer res.release();
    if (res.isNull()) return;
    try String.readHandleWriter(res, writer);
}

// Private declarations
var registered_try_call: webapi.Handle = .null;
var registered_try_construct: webapi.Handle = .null;
var lazy_try_call: webapi.Handle = .null;
var lazy_try_construct: webapi.Handle = .null;

fn getTryCallHelper() webapi.Handle {
    if (!registered_try_call.isNull()) return registered_try_call;
    if (lazy_try_call.isNull()) {
        lazy_try_call = zjb.global("Function").new(.{
            zjb.constString("fn"),
            zjb.constString("thisArg"),
            zjb.constString("args"),
            zjb.constString(
                "try { return { ok: true, value: fn.apply(thisArg, args) }; } " ++
                    "catch (err) { return { ok: false, error: String(" ++
                    "err && err.message ? err.message : err) }; }",
            ),
        });
    }
    return lazy_try_call;
}

fn getTryConstructHelper() webapi.Handle {
    if (!registered_try_construct.isNull()) return registered_try_construct;
    if (lazy_try_construct.isNull()) {
        lazy_try_construct = zjb.global("Function").new(.{
            zjb.constString("Ctor"),
            zjb.constString("args"),
            zjb.constString(
                "try { return Reflect.construct(Ctor, args); } " ++
                    "catch (_) { return null; }",
            ),
        });
    }
    return lazy_try_construct;
}
