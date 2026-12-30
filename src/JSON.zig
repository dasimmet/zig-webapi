//! Stateless wrapper for the ECMAScript `JSON` namespace (`parse`,
//! `stringify`, and exception-safe `tryParse` / `tryStringify` helpers).
//! https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const Array = webapi.Array;
const String = webapi.String;
const js = webapi.js;
const zjb = webapi.zjb;

// Public functions
/// Returns `true` if `JSON` is available in the current global scope.
pub fn isSupported() bool {
    const obj = zjb.ConstHandle.global.get("JSON", webapi.Handle);
    defer obj.release();
    return !obj.isNull();
}

/// Parses a JSON text string via `JSON.parse(text)`. Throws a JS
/// `SyntaxError` on invalid input; use `tryParse` for exception-safe parsing.
/// Caller must `.release()` the returned handle.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/parse
pub fn parse(text: []const u8) webapi.Handle {
    std.debug.assert(@intFromPtr(text.ptr) != 0 or text.len == 0);
    const s = zjb.string(text);
    defer s.release();
    return parseHandle(s);
}

/// Parses a JS string handle via `JSON.parse(text_h)`. Caller must `.release()`
/// the returned handle.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/parse
pub fn parseHandle(text_h: webapi.Handle) webapi.Handle {
    std.debug.assert(!text_h.isNull());
    return zjb.global("JSON").call("parse", .{text_h}, webapi.Handle);
}

/// Exception-safe `JSON.parse(text)` returning `null` if parsing throws.
/// Caller must `.release()` the returned handle when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/parse
pub fn tryParse(text: []const u8) ?webapi.Handle {
    std.debug.assert(@intFromPtr(text.ptr) != 0 or text.len == 0);
    const s = zjb.string(text);
    defer s.release();
    return tryParseHandle(s);
}

/// Exception-safe `JSON.parse(text_h)` returning `null` if parsing throws.
/// Caller must `.release()` the returned handle when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/parse
pub fn tryParseHandle(text_h: webapi.Handle) ?webapi.Handle {
    std.debug.assert(!text_h.isNull());
    const json_obj = zjb.global("JSON");
    const parse_fn = json_obj.get("parse", webapi.Handle);
    if (parse_fn.isNull()) {
        parse_fn.release();
        return null;
    }
    defer parse_fn.release();

    const args = Array.init();
    defer args.release();
    args.push(text_h);

    const res = js.tryCall(parse_fn, json_obj.asHandle(), args);
    defer res.release();
    if (!res.ok()) return null;
    const val = res.value();
    if (val.isNull()) {
        val.release();
        return null;
    }
    return val;
}

/// Serializes `value` via `JSON.stringify(value)` and returns the owned JS
/// string handle. Returns `.null` for values such as `undefined` or functions.
/// Caller must `.release()` the returned handle.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/stringify
pub fn stringifyHandle(value: webapi.Handle) webapi.Handle {
    return zjb.global("JSON").call("stringify", .{value}, webapi.Handle);
}

/// Serializes `value` via `JSON.stringify(value, null, space)` and returns the
/// owned JS string handle. Caller must `.release()` the returned handle.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/stringify
pub fn stringifyPrettyHandle(value: webapi.Handle, space: i32) webapi.Handle {
    std.debug.assert(space >= 0);
    return zjb.global("JSON").call(
        "stringify",
        .{ value, webapi.Handle.null, space },
        webapi.Handle,
    );
}

/// Serializes `value` to JSON into `buf` without heap allocations.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/stringify
pub fn stringify(value: webapi.Handle, buf: []u8) []u8 {
    std.debug.assert(buf.len > 0);
    const s = stringifyHandle(value);
    defer s.release();
    if (s.isNull()) return "";
    return String.readHandle(s, buf);
}

/// Serializes `value` to JSON into a newly allocated UTF-8 slice.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/stringify
pub fn stringifyAlloc(
    allocator: std.mem.Allocator,
    value: webapi.Handle,
) ![]u8 {
    const s = stringifyHandle(value);
    defer s.release();
    if (s.isNull()) return error.NullHandle;
    return String.readHandleAlloc(allocator, s);
}

/// Serializes `value` to JSON into `writer`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/stringify
pub fn stringifyWriter(
    value: webapi.Handle,
    writer: *std.Io.Writer,
) std.Io.Writer.Error!void {
    const s = stringifyHandle(value);
    defer s.release();
    if (s.isNull()) return;
    try String.readHandleWriter(s, writer);
}

/// Serializes `value` to indented JSON (`space` spaces) into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/stringify
pub fn stringifyPretty(value: webapi.Handle, space: i32, buf: []u8) []u8 {
    std.debug.assert(buf.len > 0);
    const s = stringifyPrettyHandle(value, space);
    defer s.release();
    if (s.isNull()) return "";
    return String.readHandle(s, buf);
}

/// Serializes `value` to indented JSON (`space` spaces) into an allocated
/// UTF-8 slice.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/stringify
pub fn stringifyPrettyAlloc(
    allocator: std.mem.Allocator,
    value: webapi.Handle,
    space: i32,
) ![]u8 {
    const s = stringifyPrettyHandle(value, space);
    defer s.release();
    if (s.isNull()) return error.NullHandle;
    return String.readHandleAlloc(allocator, s);
}

/// Serializes `value` to indented JSON (`space` spaces) into `writer`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/stringify
pub fn stringifyPrettyWriter(
    value: webapi.Handle,
    space: i32,
    writer: *std.Io.Writer,
) std.Io.Writer.Error!void {
    const s = stringifyPrettyHandle(value, space);
    defer s.release();
    if (s.isNull()) return;
    try String.readHandleWriter(s, writer);
}

/// Exception-safe `JSON.stringify(value)` returning `null` if serialization
/// throws (e.g. circular references or BigInt). Caller must `.release()` the
/// returned handle when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/JSON/stringify
pub fn tryStringifyHandle(value: webapi.Handle) ?webapi.Handle {
    const json_obj = zjb.global("JSON");
    const stringify_fn = json_obj.get("stringify", webapi.Handle);
    if (stringify_fn.isNull()) {
        stringify_fn.release();
        return null;
    }
    defer stringify_fn.release();

    const args = Array.init();
    defer args.release();
    args.push(value);

    const res = js.tryCall(stringify_fn, json_obj.asHandle(), args);
    defer res.release();
    if (!res.ok()) return null;
    const val = res.value();
    if (val.isNull()) {
        val.release();
        return null;
    }
    return val;
}
