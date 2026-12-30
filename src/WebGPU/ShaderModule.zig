//! Type-safe wrapper for `GPUShaderModule`, `GPUCompilationInfo`, and
//! `GPUCompilationMessage` (`WebGPU`).
//! https://developer.mozilla.org/en-US/docs/Web/API/GPUShaderModule

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const types = @import("types.zig");

// Shortcuts on imports
const ShaderModule = @This();
const Promise = webapi.Promise;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": ShaderModule = .{ .handle = .null };

// Public functions
/// Wraps a non-null JS `GPUShaderModule` handle.
pub fn fromHandle(handle: webapi.Handle) ShaderModule {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: ShaderModule) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: ShaderModule) void {
    self.handle.release();
}

/// Copies `shaderModule.label` into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUShaderModule/label
pub fn label(self: ShaderModule, buf: []u8) []u8 {
    return types.readStringProp(self.handle, "label", buf);
}

/// Sets `shaderModule.label`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUShaderModule/label
pub fn setLabel(self: ShaderModule, value: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    types.setStr(self.handle, "label", value);
}

/// Queries WGSL compilation messages (`shaderModule.getCompilationInfo`).
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUShaderModule/getCompilationInfo
pub fn getCompilationInfo(self: ShaderModule) Promise.Typed(CompilationInfo) {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const p = self.handle.call("getCompilationInfo", .{}, webapi.Handle);
    if (p.isNull()) {
        p.release();
        return .{ .promise = .null };
    }
    return .fromHandle(p);
}

// Extra classes
/// Shader module creation descriptor (`GPUShaderModuleDescriptor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUDevice/createShaderModule
pub const Descriptor = struct {
    label: ?[]const u8 = null,
    code: []const u8,

    /// Converts this descriptor into a JS `GPUShaderModuleDescriptor` handle.
    pub fn toHandle(self: Descriptor) webapi.Handle {
        std.debug.assert(self.code.len > 0);
        const obj = zjb.global("Object").new(.{});
        std.debug.assert(!obj.isNull());
        std.debug.assert(@backingInt(obj) != 0);
        types.setOptStr(obj, "label", self.label);
        types.setStr(obj, "code", self.code);
        return obj;
    }
};

/// Single WGSL diagnostic message (`GPUCompilationMessage`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCompilationMessage
pub const CompilationMessage = struct {
    handle: webapi.Handle,
    pub const @"null": CompilationMessage = .{ .handle = .null };

    /// Wraps a non-null JS `GPUCompilationMessage` handle.
    pub fn fromHandle(handle: webapi.Handle) CompilationMessage {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: CompilationMessage) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: CompilationMessage) void {
        self.handle.release();
    }

    /// Copies the diagnostic text (`msg.message`) into `buf`.
    pub fn message(self: CompilationMessage, buf: []u8) []u8 {
        return types.readStringProp(self.handle, "message", buf);
    }

    /// Returns the severity (`error`, `warning`, or `info`), or `null` if unknown.
    pub fn msgType(self: CompilationMessage) ?types.CompilationMessageType {
        std.debug.assert(!self.handle.isNull());
        var buf: [16]u8 = undefined;
        const s = types.readStringProp(self.handle, "type", &buf);
        return std.meta.stringToEnum(types.CompilationMessageType, s);
    }

    /// Returns the 1-based line number of the message.
    pub fn lineNum(self: CompilationMessage) u64 {
        return types.readU64Prop(self.handle, "lineNum");
    }

    /// Returns the 1-based UTF-16 column offset on the line.
    pub fn linePos(self: CompilationMessage) u64 {
        return types.readU64Prop(self.handle, "linePos");
    }

    /// Returns the UTF-16 code unit offset from the start of the shader source.
    pub fn offset(self: CompilationMessage) u64 {
        return types.readU64Prop(self.handle, "offset");
    }

    /// Returns the UTF-16 code unit length of the relevant source span.
    pub fn length(self: CompilationMessage) u64 {
        return types.readU64Prop(self.handle, "length");
    }
};

/// Result of `ShaderModule.getCompilationInfo()` (`GPUCompilationInfo`).
/// https://developer.mozilla.org/en-US/docs/Web/API/GPUCompilationInfo
pub const CompilationInfo = struct {
    handle: webapi.Handle,
    pub const @"null": CompilationInfo = .{ .handle = .null };

    /// Wraps a non-null JS `GPUCompilationInfo` handle.
    pub fn fromHandle(handle: webapi.Handle) CompilationInfo {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: CompilationInfo) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: CompilationInfo) void {
        self.handle.release();
    }

    /// Returns the number of compilation messages in `info.messages`.
    pub fn messageCount(self: CompilationInfo) usize {
        if (self.handle.isNull()) return 0;
        const msgs = self.handle.get("messages", webapi.Handle);
        if (msgs.isNull()) {
            msgs.release();
            return 0;
        }
        defer msgs.release();
        const raw = msgs.get("length", i32);
        return if (raw > 0) @intCast(raw) else 0;
    }

    /// Returns an owned `CompilationMessage` at `idx`, or `null` if out of bounds.
    pub fn getMessage(self: CompilationInfo, idx: usize) ?CompilationMessage {
        if (self.handle.isNull()) return null;
        const msgs = self.handle.get("messages", webapi.Handle);
        if (msgs.isNull()) {
            msgs.release();
            return null;
        }
        defer msgs.release();
        const raw_len = msgs.get("length", i32);
        const len: usize = if (raw_len > 0) @intCast(raw_len) else 0;
        if (idx >= len) return null;
        const item = msgs.indexGet(@as(i32, @intCast(idx)), webapi.Handle);
        if (item.isNull()) {
            item.release();
            return null;
        }
        return CompilationMessage.fromHandle(item);
    }

    /// Returns a stateful iterator over `CompilationInfo.messages`.
    pub fn iterate(self: CompilationInfo) MessageIterator {
        return .{
            .info = self,
            .len = self.messageCount(),
        };
    }
};

/// Stateful iterator over `CompilationMessage` entries of a `CompilationInfo`.
pub const MessageIterator = struct {
    info: CompilationInfo,
    len: usize,
    pos: usize = 0,

    /// Returns the next owned `CompilationMessage` or `null` when exhausted.
    pub fn next(self: *MessageIterator) ?CompilationMessage {
        const cur = self.pos;
        if (cur >= self.len) return null;
        self.pos += 1;
        return self.info.getMessage(cur);
    }
};
