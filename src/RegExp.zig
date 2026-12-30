//! Type-safe wrapper for the JavaScript `RegExp` built-in class and match
//! results (`RegExpExecArray`).
//! https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const RegExp = @This();
const String = webapi.String;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": RegExp = .{ .handle = .null };

// init
/// Constructs a `RegExp` from UTF-8 `pattern` and `flags`
/// (`new RegExp(pattern, flags)`). Caller must `.release()` the wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp/RegExp
pub fn init(pattern: []const u8, flags: []const u8) RegExp {
    std.debug.assert(@intFromPtr(pattern.ptr) != 0 or pattern.len == 0);
    std.debug.assert(@intFromPtr(flags.ptr) != 0 or flags.len == 0);
    const pat_s = zjb.string(pattern);
    defer pat_s.release();
    const flg_s = zjb.string(flags);
    defer flg_s.release();
    const h = zjb.global("RegExp").new(.{ pat_s, flg_s });
    std.debug.assert(!h.isNull());
    return fromHandle(h);
}

/// Constructs a `RegExp` from `pattern` with no flags (`new RegExp(pattern)`).
/// Caller must `.release()` the returned wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp/RegExp
pub fn initPattern(pattern: []const u8) RegExp {
    std.debug.assert(@intFromPtr(pattern.ptr) != 0 or pattern.len == 0);
    const pat_s = zjb.string(pattern);
    defer pat_s.release();
    const h = zjb.global("RegExp").new(.{pat_s});
    std.debug.assert(!h.isNull());
    return fromHandle(h);
}

/// Attempts to construct a `RegExp` via `webapi.js.tryConstruct`, returning
/// `null` instead of trapping WASM if `pattern` or `flags` are invalid.
/// Under strict CSPs without `'unsafe-eval'`, register a host helper via
/// `webapi.js.registerTryConstruct` during initialization.
pub fn tryInit(pattern: []const u8, flags: []const u8) ?RegExp {
    const args = webapi.Array.init();
    defer args.release();
    args.pushString(pattern);
    args.pushString(flags);
    const h = webapi.js.tryConstruct(
        zjb.global("RegExp"),
        args,
    ) orelse return null;
    return fromHandle(h);
}

/// Attempts to construct a `RegExp` with no flags via `webapi.js.tryConstruct`,
/// returning `null` instead of trapping WASM if `pattern` is invalid.
pub fn tryInitPattern(pattern: []const u8) ?RegExp {
    const args = webapi.Array.init();
    defer args.release();
    args.pushString(pattern);
    const h = webapi.js.tryConstruct(
        zjb.global("RegExp"),
        args,
    ) orelse return null;
    return fromHandle(h);
}

// Public functions
/// Returns `true` if `RegExp` is available in the current global scope.
pub fn isSupported() bool {
    std.debug.assert(@sizeOf(RegExp) == @sizeOf(webapi.Handle));
    const cls = zjb.ConstHandle.global.get("RegExp", webapi.Handle);
    defer cls.release();
    std.debug.assert(@backingInt(cls) != 0 or cls.isNull());
    return !cls.isNull();
}

/// Wraps a non-null JavaScript `RegExp` handle.
pub fn fromHandle(handle: webapi.Handle) RegExp {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: RegExp) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: RegExp) void {
    self.handle.release();
}

/// Escapes regular expression metacharacters in `literal` so it matches
/// verbatim inside a `RegExp` pattern.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp/escape_static
pub fn escape(allocator: std.mem.Allocator, literal: []const u8) ![]u8 {
    std.debug.assert(@intFromPtr(allocator.vtable) != 0);
    std.debug.assert(@intFromPtr(literal.ptr) != 0 or literal.len == 0);
    var out: std.Io.Writer.Allocating = try .initCapacity(
        allocator,
        literal.len,
    );
    errdefer out.deinit();
    for (literal) |c| {
        if (isMetaChar(c)) {
            try out.writer.writeByte('\\');
        }
        try out.writer.writeByte(c);
    }
    return try out.toOwnedSlice();
}

/// Returns the pattern text (`regExp.source`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp/source
pub fn sourceAlloc(self: RegExp, allocator: std.mem.Allocator) ![]u8 {
    return self.readStringProp(allocator, "source");
}

/// Returns the sorted flags string (`regExp.flags`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp/flags
pub fn flagsAlloc(self: RegExp, allocator: std.mem.Allocator) ![]u8 {
    return self.readStringProp(allocator, "flags");
}

/// Returns the string representation `/pattern/flags` (`regExp.toString()`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp/toString
pub fn toStringAlloc(self: RegExp, allocator: std.mem.Allocator) ![]u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const s = self.handle.call("toString", .{}, webapi.Handle);
    defer s.release();
    return try String.readHandleAlloc(allocator, s);
}

/// Returns the index at which to start the next match (`regExp.lastIndex`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp/lastIndex
pub fn lastIndex(self: RegExp) usize {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const raw = self.handle.get("lastIndex", f64);
    if (raw > 0.0 and raw < 9.0e15) {
        return @intFromFloat(raw);
    }
    return 0;
}

/// Sets `regExp.lastIndex`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp/lastIndex
pub fn setLastIndex(self: RegExp, index: usize) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.set("lastIndex", @as(f64, @floatFromInt(index)));
}

/// Reports whether the `g` flag is set (`regExp.global`).
pub fn global(self: RegExp) bool {
    return self.readBoolProp("global");
}

/// Reports whether the `i` flag is set (`regExp.ignoreCase`).
pub fn ignoreCase(self: RegExp) bool {
    return self.readBoolProp("ignoreCase");
}

/// Reports whether the `m` flag is set (`regExp.multiline`).
pub fn multiline(self: RegExp) bool {
    return self.readBoolProp("multiline");
}

/// Reports whether the `s` flag is set (`regExp.dotAll`).
pub fn dotAll(self: RegExp) bool {
    return self.readBoolProp("dotAll");
}

/// Reports whether the `u` flag is set (`regExp.unicode`).
pub fn unicode(self: RegExp) bool {
    return self.readBoolProp("unicode");
}

/// Reports whether the `v` flag is set (`regExp.unicodeSets`).
pub fn unicodeSets(self: RegExp) bool {
    return self.readBoolProp("unicodeSets");
}

/// Reports whether the `y` flag is set (`regExp.sticky`).
pub fn sticky(self: RegExp) bool {
    return self.readBoolProp("sticky");
}

/// Reports whether the `d` flag is set (`regExp.hasIndices`).
pub fn hasIndices(self: RegExp) bool {
    return self.readBoolProp("hasIndices");
}

/// Executes a match test against UTF-8 `input` (`regExp.test(input)`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp/test
pub fn testStr(self: RegExp, input: []const u8) bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@intFromPtr(input.ptr) != 0 or input.len == 0);
    const s = zjb.string(input);
    defer s.release();
    return self.testHandle(s);
}

/// Executes a match test against a JS string handle (`regExp.test(input)`).
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp/test
pub fn testHandle(self: RegExp, input_h: webapi.Handle) bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!input_h.isNull());
    return self.handle.call("test", .{input_h}, bool);
}

/// Executes a search for a match in UTF-8 `input` (`regExp.exec(input)`).
/// Caller must `.release()` the returned `Match` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp/exec
pub fn exec(self: RegExp, input: []const u8) ?Match {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@intFromPtr(input.ptr) != 0 or input.len == 0);
    const s = zjb.string(input);
    defer s.release();
    return self.execHandle(s);
}

/// Executes a search for a match in a JS string handle (`regExp.exec(input)`).
/// Caller must `.release()` the returned `Match` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/RegExp/exec
pub fn execHandle(self: RegExp, input_h: webapi.Handle) ?Match {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!input_h.isNull());
    const h = self.handle.call("exec", .{input_h}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return null;
    }
    return Match.fromHandle(h);
}

/// Matches `self` against `input` via `input.match(regExp)`.
/// Caller must `.release()` the returned `Match` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/String/match
pub fn match(self: RegExp, input: []const u8) ?Match {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@intFromPtr(input.ptr) != 0 or input.len == 0);
    const s = zjb.string(input);
    defer s.release();
    const h = s.call("match", .{self.handle}, webapi.Handle);
    if (h.isNull()) {
        h.release();
        return null;
    }
    return Match.fromHandle(h);
}

/// Returns the index of the first match via `input.search(regExp)`, or `null`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/String/search
pub fn search(self: RegExp, input: []const u8) ?usize {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@intFromPtr(input.ptr) != 0 or input.len == 0);
    const s = zjb.string(input);
    defer s.release();
    const idx = s.call("search", .{self.handle}, i32);
    if (idx >= 0) {
        return @intCast(idx);
    }
    return null;
}

/// Splits `input` using `input.split(regExp)`. Caller must `.release()` the
/// returned JS array handle.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/String/split
pub fn split(self: RegExp, input: []const u8) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@intFromPtr(input.ptr) != 0 or input.len == 0);
    const s = zjb.string(input);
    defer s.release();
    return s.call("split", .{self.handle}, webapi.Handle);
}

/// Replaces matches using `input.replace(regExp, replacement)`.
/// Caller must `.release()` the returned `String`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/String/replace
pub fn replace(
    self: RegExp,
    input: []const u8,
    replacement: []const u8,
) String {
    return self.callReplace("replace", input, replacement);
}

/// Replaces matches using `input.replace(regExp, replacement)` into an owned
/// UTF-8 slice.
pub fn replaceAlloc(
    self: RegExp,
    allocator: std.mem.Allocator,
    input: []const u8,
    replacement: []const u8,
) ![]u8 {
    const out = self.replace(input, replacement);
    defer out.release();
    return try out.readAlloc(allocator);
}

/// Replaces all matches using `input.replaceAll(regExp, replacement)`.
/// Requires `self` to have the global (`g`) flag in JavaScript.
/// Caller must `.release()` the returned `String`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/String/replaceAll
pub fn replaceAll(
    self: RegExp,
    input: []const u8,
    replacement: []const u8,
) String {
    return self.callReplace("replaceAll", input, replacement);
}

/// Replaces all matches using `input.replaceAll(regExp, replacement)` into an
/// owned UTF-8 slice.
pub fn replaceAllAlloc(
    self: RegExp,
    allocator: std.mem.Allocator,
    input: []const u8,
    replacement: []const u8,
) ![]u8 {
    const out = self.replaceAll(input, replacement);
    defer out.release();
    return try out.readAlloc(allocator);
}

// Extra classes
/// Wrapper for a JavaScript `RegExpExecArray` returned by `exec` or `match`.
pub const Match = struct {
    handle: webapi.Handle,
    pub const @"null": Match = .{ .handle = .null };

    /// Wraps a non-null JS `RegExpExecArray` handle.
    pub fn fromHandle(handle: webapi.Handle) Match {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: Match) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: Match) void {
        self.handle.release();
    }

    /// Returns the 0-based UTF-16 match start index (`match.index`).
    pub fn index(self: Match) usize {
        std.debug.assert(!self.handle.isNull());
        std.debug.assert(@backingInt(self.handle) != 0);
        const raw = self.handle.get("index", f64);
        if (raw > 0.0 and raw < 9.0e15) {
            return @intFromFloat(raw);
        }
        return 0;
    }

    /// Returns the number of entries in the match array (`match.length`).
    pub fn len(self: Match) usize {
        std.debug.assert(!self.handle.isNull());
        std.debug.assert(@backingInt(self.handle) != 0);
        const raw = self.handle.get("length", f64);
        if (raw > 0.0 and raw < 9.0e15) {
            return @intFromFloat(raw);
        }
        return 0;
    }

    /// Returns the original input string (`match.input`).
    pub fn inputAlloc(self: Match, allocator: std.mem.Allocator) ![]u8 {
        std.debug.assert(!self.handle.isNull());
        std.debug.assert(@backingInt(self.handle) != 0);
        const h = self.handle.get("input", webapi.Handle);
        defer h.release();
        return try String.readHandleAlloc(allocator, h);
    }

    /// Returns the raw JS handle for capture group `idx` (0 = full match).
    /// Caller must `.release()` the returned handle when non-null.
    pub fn groupHandle(self: Match, idx: usize) webapi.Handle {
        std.debug.assert(!self.handle.isNull());
        std.debug.assert(@backingInt(self.handle) != 0);
        return self.handle.indexGet(@as(f64, @floatFromInt(idx)), webapi.Handle);
    }

    /// Reads capture group `idx` (0 = full match) as UTF-8, or `null` if the
    /// optional group did not participate in the match.
    pub fn groupAlloc(
        self: Match,
        allocator: std.mem.Allocator,
        idx: usize,
    ) !?[]u8 {
        const h = self.groupHandle(idx);
        if (h.isNull()) {
            h.release();
            return null;
        }
        defer h.release();
        return try String.readHandleAlloc(allocator, h);
    }
};

// Private declarations
fn callReplace(
    self: RegExp,
    comptime method: []const u8,
    input: []const u8,
    replacement: []const u8,
) String {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@intFromPtr(input.ptr) != 0 or input.len == 0);
    const in_s = zjb.string(input);
    defer in_s.release();
    const rep_s = zjb.string(replacement);
    defer rep_s.release();
    const out_h = in_s.call(method, .{ self.handle, rep_s }, webapi.Handle);
    return String.fromHandle(out_h);
}

fn readBoolProp(self: RegExp, comptime prop: []const u8) bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get(prop, bool);
}

fn readStringProp(
    self: RegExp,
    allocator: std.mem.Allocator,
    comptime prop: []const u8,
) ![]u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const h = self.handle.get(prop, webapi.Handle);
    defer h.release();
    return try String.readHandleAlloc(allocator, h);
}

fn isMetaChar(c: u8) bool {
    return switch (c) {
        '.', '*', '+', '?', '^', '$', '{', '}', '(', ')', '|', '[', ']' => true,
        '\\' => true,
        else => false,
    };
}
