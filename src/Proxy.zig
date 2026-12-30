//! Type-safe wrapper for the ECMAScript `Proxy` object and `Proxy.revocable`.
//! https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Proxy

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const Proxy = @This();
const Object = webapi.Object;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": Proxy = .{ .handle = .null };

// Types
/// Optional trap dictionary passed to `Proxy.init` or `Proxy.revocable`.
/// Fields left `null` are omitted so JS forwards directly to the target.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Proxy#handler_functions
pub const Handler = struct {
    get: ?webapi.Handle = null,
    set: ?webapi.Handle = null,
    has: ?webapi.Handle = null,
    delete_property: ?webapi.Handle = null,
    own_keys: ?webapi.Handle = null,
    get_own_property_descriptor: ?webapi.Handle = null,
    define_property: ?webapi.Handle = null,
    apply: ?webapi.Handle = null,
    construct: ?webapi.Handle = null,

    /// Serializes the configured trap callbacks into a JS handler object.
    /// Caller must `.release()` the returned handle.
    pub fn toHandle(self: Handler) webapi.Handle {
        const obj = Object.init();
        if (self.get) |h| obj.set("get", h);
        if (self.set) |h| obj.set("set", h);
        if (self.has) |h| obj.set("has", h);
        if (self.delete_property) |h| obj.set("deleteProperty", h);
        if (self.own_keys) |h| obj.set("ownKeys", h);
        if (self.get_own_property_descriptor) |h| {
            obj.set("getOwnPropertyDescriptor", h);
        }
        if (self.define_property) |h| obj.set("defineProperty", h);
        if (self.apply) |h| obj.set("apply", h);
        if (self.construct) |h| obj.set("construct", h);
        return obj.handle;
    }
};

/// Result of `Proxy.revocable(target, handler)`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Proxy/revocable
pub const Revocable = struct {
    handle: webapi.Handle,
    pub const @"null": Revocable = .{ .handle = .null };

    /// Wraps a non-null JS revocable proxy result handle.
    pub fn fromHandle(handle: webapi.Handle) Revocable {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: Revocable) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: Revocable) void {
        self.handle.release();
    }

    /// Returns the created `Proxy`. Caller must `.release()`.
    pub fn proxy(self: Revocable) Proxy {
        std.debug.assert(!self.handle.isNull());
        const h = self.handle.get("proxy", webapi.Handle);
        if (h.isNull()) return .null;
        return Proxy.fromHandle(h);
    }

    /// Permanently disables the associated proxy (`result.revoke()`).
    pub fn revoke(self: Revocable) void {
        std.debug.assert(!self.handle.isNull());
        self.handle.call("revoke", .{}, void);
    }
};

// init
/// Creates a `new Proxy(target, handler)`. Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Proxy/Proxy
pub fn init(target: webapi.Handle, handler: Handler) Proxy {
    std.debug.assert(!target.isNull());
    const handler_h = handler.toHandle();
    defer handler_h.release();
    return initHandle(target, handler_h);
}

/// Creates a `new Proxy(target, handler_h)` using a raw JS handler object.
/// Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Proxy/Proxy
pub fn initHandle(target: webapi.Handle, handler_h: webapi.Handle) Proxy {
    std.debug.assert(!target.isNull());
    std.debug.assert(!handler_h.isNull());
    const h = zjb.global("Proxy").new(.{ target, handler_h });
    std.debug.assert(!h.isNull());
    return fromHandle(h);
}

// Public functions
/// Returns `true` if `Proxy` is available in the current global scope.
pub fn isSupported() bool {
    const cls = zjb.ConstHandle.global.get("Proxy", webapi.Handle);
    defer cls.release();
    return !cls.isNull();
}

/// Creates a revocable proxy via `Proxy.revocable(target, handler)`.
/// Caller must `.release()` the returned `Revocable`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Proxy/revocable
pub fn revocable(target: webapi.Handle, handler: Handler) Revocable {
    std.debug.assert(!target.isNull());
    const handler_h = handler.toHandle();
    defer handler_h.release();
    return revocableHandle(target, handler_h);
}

/// Creates a revocable proxy via `Proxy.revocable(target, handler_h)`.
/// Caller must `.release()` the returned `Revocable`.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Proxy/revocable
pub fn revocableHandle(target: webapi.Handle, handler_h: webapi.Handle) Revocable {
    std.debug.assert(!target.isNull());
    std.debug.assert(!handler_h.isNull());
    const h = zjb.global("Proxy").call(
        "revocable",
        .{ target, handler_h },
        webapi.Handle,
    );
    std.debug.assert(!h.isNull());
    return Revocable.fromHandle(h);
}

/// Wraps a non-null JavaScript `Proxy` handle.
pub fn fromHandle(handle: webapi.Handle) Proxy {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: Proxy) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: Proxy) void {
    self.handle.release();
}
