//! DOM input echo and global keyboard event demo, wired to update the WebGL
//! 2D canvas banner text on input changes.

// Imports
const std = @import("std");
const webapi = @import("webapi");
const WebGLDemo = @import("WebGLDemo.zig");

// Shortcuts on imports
const DomEventsDemo = @This();
const dom = webapi.dom;
const Event = webapi.Event;

// File-level struct members
webgl: ?*WebGLDemo = null,
buf: std.Io.Writer.Allocating,
keydown_resolved: bool = false,
last_input_len: usize = 0,

// deinit
/// Releases the reusable string buffer owned by this demo.
pub fn deinit(self: *DomEventsDemo) void {
    self.buf.deinit();
}

// Public functions
/// Attaches `#text-input` and `window` `keydown` listeners.
pub fn bind(self: *DomEventsDemo, webgl: *WebGLDemo) void {
    self.webgl = webgl;
    if (dom.document().getElementById("text-input")) |input| {
        defer input.release();
        input.addEventListener("input", DomEventsDemo, self, onTextInput);
    }
    dom.window().addEventListener("keydown", DomEventsDemo, self, onWindowKeydown);
}

/// Reads `#text-input`'s current value into the reusable buffer if non-empty,
/// otherwise returns `fallback`.
pub fn readInputOrFallback(
    self: *DomEventsDemo,
    fallback: []const u8,
) []const u8 {
    if (dom.document().getElementById("text-input")) |el| {
        defer el.release();
        self.buf.clearRetainingCapacity();
        if (el.getValueWriter(&self.buf.writer) catch false) {
            const val = self.buf.written();
            return if (val.len > 0) val else fallback;
        }
    }
    return fallback;
}

// Private declarations
fn onTextInput(self: *DomEventsDemo, ev: Event.InputEvent) void {
    const target_h = ev.asEvent().target();
    if (target_h.isNull()) return;
    defer target_h.release();

    const target_el = dom.Element.fromHandle(target_h);
    self.buf.clearRetainingCapacity();
    if (!(target_el.getValueWriter(&self.buf.writer) catch return)) return;
    const val = self.buf.written();

    dom.document().setElemText(
        "echo-output",
        if (val.len > 0) val else "(empty)",
    );
    if (self.webgl) |wgl| {
        wgl.updateBannerText(val);
    }
    const val_len = val.len;

    if (self.keydown_resolved) {
        self.keydown_resolved = false;
    } else {
        var type_buf: [64]u8 = undefined;
        const input_type = ev.inputType(&type_buf);
        self.buf.clearRetainingCapacity();
        const has_data = ev.dataWriter(&self.buf.writer) catch false;
        const data_opt: ?[]const u8 = if (has_data) self.buf.written() else null;
        if (deriveInputKey(input_type, data_opt, val_len, self.last_input_len)) |lbl| {
            dom.document().setElemText("key-output", lbl);
        }
    }
    self.last_input_len = val_len;
}

fn onWindowKeydown(self: *DomEventsDemo, ev: Event.KeyboardEvent) void {
    var key_buf: [64]u8 = undefined;
    const key_name = ev.key(&key_buf);
    const resolved = key_name.len > 0 and
        !std.mem.eql(u8, key_name, "Unidentified") and
        !std.mem.eql(u8, key_name, "Process") and
        !std.mem.eql(u8, key_name, "undefined");

    if (resolved) {
        self.keydown_resolved = true;
        const label = if (std.mem.eql(u8, key_name, " ")) "Space" else key_name;
        dom.document().setElemText("key-output", label);
    } else {
        self.keydown_resolved = false;
    }
}

fn deriveInputKey(
    input_type: []const u8,
    data_opt: ?[]const u8,
    cur_len: usize,
    prev_len: usize,
) ?[]const u8 {
    if (std.mem.eql(u8, input_type, "deleteContentBackward") or
        std.mem.eql(u8, input_type, "deleteWordBackward") or
        std.mem.eql(u8, input_type, "deleteSoftLineBackward") or
        std.mem.eql(u8, input_type, "deleteHardLineBackward"))
    {
        return "Backspace";
    }
    if (std.mem.eql(u8, input_type, "deleteContentForward") or
        std.mem.eql(u8, input_type, "deleteWordForward") or
        std.mem.eql(u8, input_type, "deleteSoftLineForward") or
        std.mem.eql(u8, input_type, "deleteHardLineForward"))
    {
        return "Delete";
    }
    if (std.mem.eql(u8, input_type, "insertLineBreak") or
        std.mem.eql(u8, input_type, "insertParagraph"))
    {
        return "Enter";
    }

    if (data_opt) |d| {
        if (d.len > 0) {
            if (std.mem.eql(u8, input_type, "insertCompositionText")) {
                if (cur_len < prev_len) return "Backspace";
                const last_cp = lastUtf8CodepointSlice(d);
                if (cur_len == prev_len + last_cp.len) {
                    return if (std.mem.eql(u8, last_cp, " ")) "Space" else last_cp;
                }
                return d;
            }
            return if (std.mem.eql(u8, d, " ")) "Space" else d;
        }
    }

    if (cur_len < prev_len) return "Backspace";
    if (input_type.len > 0) return input_type;
    return null;
}

fn lastUtf8CodepointSlice(s: []const u8) []const u8 {
    if (s.len == 0) return "";
    var i = s.len - 1;
    while (i > 0 and (s[i] & 0xC0) == 0x80) {
        i -= 1;
    }
    return s[i..];
}
