//! WorkerNavigator Web API interface representing navigator subset in Workers.
//! https://developer.mozilla.org/en-US/docs/Web/API/WorkerNavigator

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");

// Shortcuts on imports
const WorkerNavigator = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": WorkerNavigator = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS WorkerNavigator handle.
pub fn fromHandle(handle: webapi.Handle) WorkerNavigator {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: WorkerNavigator) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: WorkerNavigator) void {
    self.handle.release();
}

/// Returns the number of logical processors available to run threads.
/// https://developer.mozilla.org/en-US/docs/Web/API/WorkerNavigator/hardwareConcurrency
pub fn hardwareConcurrency(self: WorkerNavigator) u32 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const raw = self.handle.get("hardwareConcurrency", i32);
    return if (raw > 0) @intCast(raw) else 0;
}

/// Returns true if the browser reports network connectivity.
/// https://developer.mozilla.org/en-US/docs/Web/API/WorkerNavigator/onLine
pub fn onLine(self: WorkerNavigator) bool {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    return self.handle.get("onLine", bool);
}

/// Copies the user agent string into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/WorkerNavigator/userAgent
pub fn userAgent(self: WorkerNavigator, buf: []u8) []u8 {
    return self.readStringProp("userAgent", buf);
}

/// Copies the preferred UI language string into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/WorkerNavigator/language
pub fn language(self: WorkerNavigator, buf: []u8) []u8 {
    return self.readStringProp("language", buf);
}

/// Copies the platform identifier string into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/WorkerNavigator/platform
pub fn platform(self: WorkerNavigator, buf: []u8) []u8 {
    return self.readStringProp("platform", buf);
}

/// Returns the typed `StorageManager` from `navigator.storage`, or `.null` if
/// unsupported in this Worker context. Caller must `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/WorkerNavigator/storage
pub fn storage(self: WorkerNavigator) webapi.dom.StorageManager {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const h = self.handle.get("storage", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return webapi.dom.StorageManager.fromHandle(h);
}

/// Returns the typed `LockManager` from `navigator.locks`, or `.null` if
/// unsupported in this Worker context. Caller must `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/WorkerNavigator/locks
pub fn locks(self: WorkerNavigator) webapi.dom.LockManager {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const h = self.handle.get("locks", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return webapi.dom.LockManager.fromHandle(h);
}

/// Returns the `WebGPU` (`GPU`) entrypoint from `navigator.gpu`, or `.null` if
/// unsupported in this Worker context. Caller must `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/WorkerNavigator/gpu
pub fn gpu(self: WorkerNavigator) webapi.WebGPU {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const h = self.handle.get("gpu", webapi.Handle);
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return webapi.WebGPU.fromHandle(h);
}

// Extra classes and constants

// Private declarations
fn readStringProp(
    self: WorkerNavigator,
    comptime prop: []const u8,
    buf: []u8,
) []u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(buf.len > 0);
    const h = self.handle.get(prop, zjb.Handle);
    defer h.release();
    if (h.isNull()) return "";
    return webapi.String.readHandle(h, buf);
}
