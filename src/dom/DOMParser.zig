//! DOMParser Web API interface for parsing XML, SVG, or HTML markup strings
//! into a detached `Document`.
//! https://developer.mozilla.org/en-US/docs/Web/API/DOMParser

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const Document = @import("Document.zig");

// Shortcuts on imports
const DOMParser = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": DOMParser = .{ .handle = .null };

// init
/// Creates a new `DOMParser` instance. Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/DOMParser/DOMParser
pub fn init() DOMParser {
    const h = zjb.global("DOMParser").new(.{});
    std.debug.assert(!h.isNull());
    std.debug.assert(@backingInt(h) != 0);
    return fromHandle(h);
}

// Public functions
/// Returns `true` if `DOMParser` is available in the current global scope.
pub fn isSupported() bool {
    const cls = zjb.ConstHandle.global.get("DOMParser", webapi.Handle);
    defer cls.release();
    return !cls.isNull();
}

/// Wraps a non-null JS `DOMParser` handle.
pub fn fromHandle(handle: webapi.Handle) DOMParser {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: DOMParser) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: DOMParser) void {
    self.handle.release();
}

/// Parses `source` markup using `mime_type` (e.g. `"text/html"`,
/// `"image/svg+xml"`, `"application/xml"`) into a detached `Document`.
/// Caller must `.release()` the returned `Document`.
/// https://developer.mozilla.org/en-US/docs/Web/API/DOMParser/parseFromString
pub fn parseFromString(
    self: DOMParser,
    source: []const u8,
    mime_type: []const u8,
) Document {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(mime_type.len > 0);
    const src_h = zjb.string(source);
    defer src_h.release();
    const mime_h = zjb.string(mime_type);
    defer mime_h.release();
    const doc = self.handle.call(
        "parseFromString",
        .{ src_h, mime_h },
        webapi.Handle,
    );
    if (doc.isNull()) {
        doc.release();
        return .null;
    }
    return Document.fromHandle(doc);
}
