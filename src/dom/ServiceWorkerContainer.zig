//! ServiceWorkerContainer Web API interface for managing service workers.
//! https://developer.mozilla.org/en-US/docs/Web/API/ServiceWorkerContainer

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");

// Shortcuts on imports
const ServiceWorkerContainer = @This();
const dom = webapi.dom;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": ServiceWorkerContainer = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `ServiceWorkerContainer` handle.
pub fn fromHandle(handle: webapi.Handle) ServiceWorkerContainer {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: ServiceWorkerContainer) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: ServiceWorkerContainer) void {
    self.handle.release();
}

/// Registers a service worker script at `script_url` and returns a Promise.
/// https://developer.mozilla.org/en-US/docs/Web/API/ServiceWorkerContainer
pub fn register(
    self: ServiceWorkerContainer,
    script_url: []const u8,
) webapi.Handle {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(script_url.len > 0);
    const url_s = zjb.string(script_url);
    defer url_s.release();
    return self.handle.call("register", .{url_s}, webapi.Handle);
}

/// Attaches a context-bound listener receiving `webapi.Event.EventFor(event)`.
pub fn addEventListener(
    self: ServiceWorkerContainer,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(event.len > 0);
    webapi.boundEventListenerTyped(
        Context,
        webapi.Event.EventFor(event),
        event,
        self.handle,
        f,
        ctx,
    );
}

/// Attaches an owned-handle typed listener receiving
/// `webapi.Event.EventFor(event)`.
pub fn addEventListenerOwned(
    self: ServiceWorkerContainer,
    comptime event: []const u8,
    comptime Context: type,
    ctx: *Context,
    comptime f: *const fn (*Context, webapi.Event.EventFor(event)) void,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(event.len > 0);
    webapi.boundEventListenerTypedOwned(
        Context,
        webapi.Event.EventFor(event),
        event,
        self.handle,
        f,
        ctx,
    );
}
