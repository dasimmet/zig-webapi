//! Type-safe wrapper for the browser `File` Web API (`File extends Blob`).
//! https://developer.mozilla.org/en-US/docs/Web/API/File

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const File = @This();
const Blob = webapi.Blob;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": File = .{ .handle = .null };

// Types
/// Options object (`FilePropertyBag`) passed to `File` constructors.
/// https://developer.mozilla.org/en-US/docs/Web/API/File/File#options
pub const Options = struct {
    type: ?[]const u8 = null,
    endings: ?Blob.Endings = null,
    last_modified: ?i64 = null,

    /// Converts these options into a JavaScript `FilePropertyBag` object handle.
    pub fn toHandle(self: Options) webapi.Handle {
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);

        if (self.type) |mime| {
            const mime_s = zjb.string(mime);
            defer mime_s.release();
            obj.set("type", mime_s);
        }
        if (self.endings) |endings| {
            obj.set("endings", webapi.constTagName(endings));
        }
        if (self.last_modified) |lm| {
            obj.set("lastModified", @as(f64, @floatFromInt(lm)));
        }
        return obj;
    }
};

// Public functions
/// Returns true if `File` is available in the current global scope.
pub fn isSupported() bool {
    const cls = zjb.ConstHandle.global.get("File", webapi.Handle);
    defer cls.release();
    return !cls.isNull();
}

/// Constructs a `File` from a JS array handle of parts, `file_name`, and
/// optional `Options`.
/// https://developer.mozilla.org/en-US/docs/Web/API/File/File
pub fn init(parts: webapi.Handle, file_name: []const u8, options: ?Options) File {
    std.debug.assert(!parts.isNull());
    std.debug.assert(@backingInt(parts) != 0);
    std.debug.assert(file_name.len > 0);

    const name_s = zjb.string(file_name);
    defer name_s.release();
    const ctor = zjb.global("File");
    if (options) |opt| {
        const opts_h = opt.toHandle();
        defer opts_h.release();
        return fromHandle(ctor.new(.{ parts, name_s, opts_h }));
    }
    return fromHandle(ctor.new(.{ parts, name_s }));
}

/// Constructs a `File` copying `data` bytes with `file_name` and optional `Options`.
/// https://developer.mozilla.org/en-US/docs/Web/API/File/File
pub fn fromBytes(
    data: []const u8,
    file_name: []const u8,
    options: ?Options,
) File {
    std.debug.assert(@intFromPtr(data.ptr) != 0 or data.len == 0);
    std.debug.assert(data.len <= 1024 * 1024 * 512);

    const bytes_view = webapi.Uint8Array.viewOf(data);
    defer bytes_view.release();
    const parts = zjb.global("Array").new(.{bytes_view.handle});
    defer parts.release();
    return init(parts, file_name, options);
}

/// Constructs a `File` from UTF-8 `data` with `file_name` and optional `Options`.
/// https://developer.mozilla.org/en-US/docs/Web/API/File/File
pub fn fromText(
    data: []const u8,
    file_name: []const u8,
    options: ?Options,
) File {
    std.debug.assert(@intFromPtr(data.ptr) != 0 or data.len == 0);
    std.debug.assert(data.len <= 1024 * 1024 * 512);

    const text_s = zjb.string(data);
    defer text_s.release();
    const parts = zjb.global("Array").new(.{text_s});
    defer parts.release();
    return init(parts, file_name, options);
}

/// Constructs a `File` wrapping an existing `Blob` with `file_name` and
/// optional `Options`.
/// https://developer.mozilla.org/en-US/docs/Web/API/File/File
pub fn fromBlob(
    blob: Blob,
    file_name: []const u8,
    options: ?Options,
) File {
    std.debug.assert(!blob.isNull());
    const parts = zjb.global("Array").new(.{blob.handle});
    defer parts.release();
    return init(parts, file_name, options);
}

/// Wraps a non-null JS `File` handle.
pub fn fromHandle(handle: webapi.Handle) File {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns a non-owning `Blob` view over this `File` (`File extends Blob`).
pub fn asBlob(self: File) Blob {
    return Blob.fromHandle(self.handle);
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: File) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: File) void {
    self.handle.release();
}

/// Copies the file name (`file.name`) into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/File/name
pub fn name(self: File, buf: []u8) []u8 {
    return readStringProp(self.handle, "name", buf);
}

/// Copies the relative path (`file.webkitRelativePath`) into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/File/webkitRelativePath
pub fn webkitRelativePath(self: File, buf: []u8) []u8 {
    return readStringProp(self.handle, "webkitRelativePath", buf);
}

/// Returns the last-modified timestamp in milliseconds since the Unix epoch.
/// https://developer.mozilla.org/en-US/docs/Web/API/File/lastModified
pub fn lastModified(self: File) i64 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const raw = self.handle.get("lastModified", f64);
    return @intFromFloat(raw);
}

/// Returns the file size in bytes (`Blob.size`).
/// https://developer.mozilla.org/en-US/docs/Web/API/Blob/size
pub fn size(self: File) u64 {
    return self.asBlob().size();
}

/// Copies the MIME type string (`Blob.type`) into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Blob/type
pub fn mimeType(self: File, buf: []u8) []u8 {
    return self.asBlob().mimeType(buf);
}

/// Creates a `Blob` containing the data in `[start, end)` of this file.
/// https://developer.mozilla.org/en-US/docs/Web/API/Blob/slice
pub fn slice(
    self: File,
    start: ?i64,
    end: ?i64,
    content_type: ?[]const u8,
) Blob {
    return self.asBlob().slice(start, end, content_type);
}

/// Reads the `File` contents as a UTF-8 string into a `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Blob/text
pub fn text(self: File) webapi.Promise {
    return self.asBlob().text();
}

/// Reads the `File` contents as an `ArrayBuffer` into a `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Blob/arrayBuffer
pub fn arrayBuffer(self: File) webapi.Promise {
    return self.asBlob().arrayBuffer();
}

/// Reads the `File` contents as a `Uint8Array` into a `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/Blob/bytes
pub fn bytes(self: File) webapi.Promise {
    return self.asBlob().bytes();
}

/// Returns an owned JS handle to a `ReadableStream` for the `File` contents.
/// https://developer.mozilla.org/en-US/docs/Web/API/Blob/stream
pub fn stream(self: File) webapi.Handle {
    return self.asBlob().stream();
}

// Extra classes and constants
/// Typed view over a browser `FileList` (e.g. `DataTransfer.files` or
/// `HTMLInputElement.files`).
/// https://developer.mozilla.org/en-US/docs/Web/API/FileList
pub const List = struct {
    handle: webapi.Handle,

    pub const @"null": List = .{ .handle = .null };

    /// Wraps a non-null JS `FileList` handle.
    pub fn fromHandle(handle: webapi.Handle) List {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns true if the underlying JS handle is null or undefined.
    pub fn isNull(self: List) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: List) void {
        self.handle.release();
    }

    /// Returns the number of `File` entries in the list (`fileList.length`).
    pub fn len(self: List) usize {
        if (self.handle.isNull()) return 0;
        const raw = self.handle.get("length", i32);
        return if (raw > 0) @intCast(raw) else 0;
    }

    /// Returns an owned `File` at `idx`, or `null` if out of bounds.
    /// https://developer.mozilla.org/en-US/docs/Web/API/FileList/item
    pub fn get(self: List, idx: usize) ?File {
        if (idx >= self.len()) return null;
        const item = self.handle.call(
            "item",
            .{@as(i32, @intCast(idx))},
            webapi.Handle,
        );
        if (item.isNull()) {
            item.release();
            return null;
        }
        return File.fromHandle(item);
    }

    /// Returns a stateful `Iterator` over the `File` entries in this list.
    pub fn iterate(self: List) Iterator {
        return .{
            .list = self,
            .len = self.len(),
        };
    }
};

/// Stateful iterator over the `File` entries of a `File.List`.
pub const Iterator = struct {
    list: List,
    len: usize,
    pos: usize = 0,

    /// Returns the next owned `File` or `null` when exhausted.
    pub fn next(self: *Iterator) ?File {
        const cur = self.pos;
        if (cur >= self.len) return null;
        self.pos += 1;
        return self.list.get(cur);
    }
};

// Private helpers
fn readStringProp(h: webapi.Handle, comptime prop: []const u8, buf: []u8) []u8 {
    std.debug.assert(!h.isNull());
    std.debug.assert(buf.len > 0);
    const val_h = h.get(prop, webapi.Handle);
    defer val_h.release();
    if (val_h.isNull()) return "";
    return webapi.String.readHandle(val_h, buf);
}
