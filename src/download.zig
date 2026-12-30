//! Browser file download trigger from raw byte slices via temporary `Blob`
//! object URLs and `<a download>` anchor clicks.

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const zjb = webapi.zjb;

// Types
/// File payload, target filename, and MIME type passed to `download.bytes`.
pub const Options = struct {
    bytes: []const u8,
    filename: []const u8,
    mimetype: []const u8 = "application/octet-stream",
};

// Public functions
/// Triggers a browser file download of `opt.bytes` named `opt.filename`.
pub fn bytes(opt: Options) void {
    _ = std;
    const bytes_blob = webapi.Blob.fromBytes(opt.bytes, .{
        .type = opt.mimetype,
    });
    defer bytes_blob.release();

    const bytes_url = webapi.URL.createObjectURL(bytes_blob);
    defer bytes_url.release();

    const fname = zjb.string(opt.filename);
    defer fname.release();

    const a = zjb.global("document").call(
        "createElement",
        .{zjb.constString("a")},
        webapi.Handle,
    );
    defer a.release();

    a.set("href", bytes_url);
    a.set("download", fname);

    const style = a.get("style", webapi.Handle);
    defer style.release();
    style.set("display", zjb.constString("none"));

    const body = webapi.dom.document().body() orelse unreachable;
    defer body.release();

    body.appendChild(.fromHandle(a));

    a.call("click", .{}, void);
    a.call("remove", .{}, void);
}
