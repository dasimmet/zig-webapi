//! StorageManager Web API interface for quota estimation, persistence, and
//! Origin Private File System (`getDirectory`) access.
//! https://developer.mozilla.org/en-US/docs/Web/API/StorageManager

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");

// Shortcuts on imports
const StorageManager = @This();
const zjb = webapi.zjb;

// File-level struct members
handle: zjb.Handle,
pub const @"null": StorageManager = .{ .handle = .null };

// Types
/// Wrapper around the object resolved by `StorageManager.estimate()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/StorageManager/estimate
pub const Estimate = struct {
    handle: zjb.Handle,
    pub const @"null": Estimate = .{ .handle = .null };

    /// Wraps a non-null JS `StorageEstimate` handle.
    pub fn fromHandle(handle: zjb.Handle) Estimate {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: Estimate) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: Estimate) void {
        self.handle.release();
    }

    /// Returns the approximate storage quota in bytes.
    pub fn quota(self: Estimate) u64 {
        std.debug.assert(!self.handle.isNull());
        const raw = self.handle.get("quota", f64);
        if (raw > 0.0 and raw < 1.8e19) return @intFromFloat(raw);
        return 0;
    }

    /// Returns the approximate storage usage in bytes.
    pub fn usage(self: Estimate) u64 {
        std.debug.assert(!self.handle.isNull());
        const raw = self.handle.get("usage", f64);
        if (raw > 0.0 and raw < 1.8e19) return @intFromFloat(raw);
        return 0;
    }
};

// Public functions
/// Wraps a non-null JS `StorageManager` handle.
pub fn fromHandle(handle: zjb.Handle) StorageManager {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: StorageManager) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: StorageManager) void {
    self.handle.release();
}

/// Queries estimated quota and usage for this origin. Caller must `.release()`
/// the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/StorageManager/estimate
pub fn estimate(self: StorageManager) webapi.Promise.Typed(Estimate) {
    std.debug.assert(!self.handle.isNull());
    const p = self.handle.call("estimate", .{}, zjb.Handle);
    std.debug.assert(!p.isNull());
    return .fromHandle(p);
}

/// Checks whether storage for this origin has been marked persistent.
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/StorageManager/persisted
pub fn persisted(self: StorageManager) webapi.Promise {
    std.debug.assert(!self.handle.isNull());
    const p = self.handle.call("persisted", .{}, zjb.Handle);
    std.debug.assert(!p.isNull());
    return .fromHandle(p);
}

/// Requests persistent storage permission for this origin.
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/StorageManager/persist
pub fn persist(self: StorageManager) webapi.Promise {
    std.debug.assert(!self.handle.isNull());
    const p = self.handle.call("persist", .{}, zjb.Handle);
    std.debug.assert(!p.isNull());
    return .fromHandle(p);
}

/// Resolves to the Origin Private File System root
/// `FileSystemDirectoryHandle`. Caller must `.release()` the returned
/// `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/StorageManager/getDirectory
pub fn getDirectory(self: StorageManager) webapi.Promise {
    std.debug.assert(!self.handle.isNull());
    const p = self.handle.call("getDirectory", .{}, zjb.Handle);
    std.debug.assert(!p.isNull());
    return .fromHandle(p);
}
