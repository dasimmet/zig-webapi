//! ServiceWorker Web API interface representing a service worker instance.
//! https://developer.mozilla.org/en-US/docs/Web/API/ServiceWorker

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");

// Shortcuts on imports
const ServiceWorker = @This();
const dom = webapi.dom;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": ServiceWorker = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `ServiceWorker` handle.
pub fn fromHandle(handle: webapi.Handle) ServiceWorker {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns true if the underlying JS handle is null or undefined.
pub fn isNull(self: ServiceWorker) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: ServiceWorker) void {
    self.handle.release();
}

/// Reads JS property `field` as `RetType`.
pub fn get(
    self: ServiceWorker,
    comptime field: []const u8,
    RetType: type,
) RetType {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(field.len > 0);
    return self.handle.get(field, RetType);
}

/// Sends a structured message to the service worker.
/// https://developer.mozilla.org/en-US/docs/Web/API/ServiceWorker/postMessage
pub fn postMessage(self: ServiceWorker, message: webapi.Handle) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!message.isNull());
    self.handle.call("postMessage", .{message}, void);
}

/// Attaches a context-bound listener receiving `webapi.Event.EventFor(event)`.
pub fn addEventListener(
    self: ServiceWorker,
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
    self: ServiceWorker,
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
