//! Browser JavaScript `console` logging wrappers (`log`, `debug`, `@"error"`)
//! and a `std.Options.logFn` adapter (`rootLogFn`).
//! https://developer.mozilla.org/en-US/docs/Web/API/console

// 1. Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// 2. Shortcuts on imports
const zjb = webapi.zjb;

// 7. Public functions
/// Logs a list of `zjb` values prefixed with `prefix` to `console.log`.
pub fn log(comptime prefix: []const u8, args: anytype) void {
    logFn("log", .{zjb.constString(prefix)} ++ args);
}

/// Logs a list of `zjb` values prefixed with `prefix` to `console.debug`.
pub fn debug(comptime prefix: []const u8, args: anytype) void {
    logFn("debug", .{zjb.constString(prefix)} ++ args);
}

/// Logs a list of `zjb` values prefixed with `prefix` to `console.error`.
pub fn @"error"(comptime prefix: []const u8, args: anytype) void {
    logFn("error", .{zjb.constString(prefix)} ++ args);
}

/// Custom log handler for Zig's `std.log` infrastructure that routes all log
/// scopes and levels to the browser's native JavaScript console, dumping stack
/// traces when available.
pub fn rootLogFn(
    comptime message_level: std.log.Level,
    comptime scope: @EnumLiteral(),
    comptime format: []const u8,
    args: anytype,
) void {
    if (std.debug.sys_can_stack_trace) {
        var stack = std.Io.Writer.Allocating.init(std.heap.wasm_allocator);
        defer stack.deinit();
        std.debug.dumpCurrentStackTraceToWriter(
            @returnAddress(),
            &stack.writer,
        ) catch unreachable;
        printLog("debug", "trace:\n{s}\n", .{stack.written()});
    }
    const level = switch (message_level) {
        .debug => "debug",
        .err => "error",
        .info => "info",
        .warn => "warn",
    };

    if (scope == .default) {
        printLog(level, format, args);
    } else {
        printLog(level, "log scope: {}\n" ++ format, .{scope} ++ args);
    }
}

// Private declarations
var log_writer: std.Io.Writer.Allocating = .init(std.heap.wasm_allocator);

fn printLog(
    comptime level: []const u8,
    comptime fmt: []const u8,
    args: anytype,
) void {
    log_writer.clearRetainingCapacity();
    log_writer.writer.print(fmt, args) catch @panic("OOM");
    const arg_str = log_writer.written();
    const arg_handle = zjb.string(arg_str);
    defer arg_handle.release();
    logFn(level, .{arg_handle});
}

fn logFn(comptime method: []const u8, args: anytype) void {
    zjb.global("console").call(method, args, void);
}
