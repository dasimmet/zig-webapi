//! Type-safe wrappers for the browser WebRTC Web APIs:
//! `RTCPeerConnection`, `RTCDataChannel`, `RTCSessionDescription`,
//! `RTCIceCandidate`, `RTCConfiguration`, and `RTCIceServer`.
//! https://developer.mozilla.org/en-US/docs/Web/API/WebRTC_API

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const zjb = webapi.zjb;

// Types
/// Representation of an ICE server configuration in WebRTC (`RTCIceServer`).
/// https://developer.mozilla.org/en-US/docs/Web/API/RTCIceServer
pub const RTCIceServer = struct {
    urls: []const u8,
    username: ?[]const u8 = null,
    credential: ?[]const u8 = null,
};

/// WebRTC peer connection configuration (`RTCConfiguration`).
/// https://developer.mozilla.org/en-US/docs/Web/API/RTCConfiguration
pub const RTCConfiguration = struct {
    iceServers: []const RTCIceServer = &.{},
    iceCandidatePoolSize: u8 = 0,

    /// Serializes this configuration as JSON into `buf`.
    pub fn stringify(self: RTCConfiguration, buf: []u8) ![]u8 {
        var fixed: std.Io.Writer = .fixed(buf);
        try self.stringifyWriter(&fixed);
        return fixed.buffered();
    }

    /// Serializes this configuration as JSON into an allocated slice.
    pub fn stringifyAlloc(
        self: RTCConfiguration,
        allocator: std.mem.Allocator,
    ) ![]u8 {
        var out: std.Io.Writer.Allocating = .init(allocator);
        errdefer out.deinit();
        try self.stringifyWriter(&out.writer);
        return try out.toOwnedSlice();
    }

    /// Serializes this configuration as JSON into `writer`.
    pub fn stringifyWriter(
        self: RTCConfiguration,
        writer: *std.Io.Writer,
    ) std.Io.Writer.Error!void {
        try writer.print("{f}", .{std.json.fmt(self, .{
            .emit_null_optional_fields = false,
        })});
    }

    /// Converts this configuration into a JavaScript `RTCConfiguration` object
    /// handle. Caller must `.release()` the returned handle.
    pub fn toHandle(self: RTCConfiguration) webapi.Handle {
        const config = webapi.Object.init();
        const ice_servers = webapi.Array.init();
        defer ice_servers.release();

        for (self.iceServers) |server| {
            const s = webapi.Object.init();
            defer s.release();
            s.setString("urls", server.urls);
            if (server.username) |u| s.setString("username", u);
            if (server.credential) |c| s.setString("credential", c);
            ice_servers.push(s.handle);
        }
        config.set("iceServers", ice_servers.handle);
        config.set(
            "iceCandidatePoolSize",
            @as(i32, self.iceCandidatePoolSize),
        );
        return config.handle;
    }
};

/// Type-safe wrapper for a browser `RTCDataChannel`.
/// https://developer.mozilla.org/en-US/docs/Web/API/RTCDataChannel
pub const RTCDataChannel = struct {
    handle: webapi.Handle,

    pub const @"null": RTCDataChannel = .{ .handle = .null };

    /// Wraps a non-null JS `RTCDataChannel` handle.
    pub fn fromHandle(handle: webapi.Handle) RTCDataChannel {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Releases the underlying JS handle.
    pub fn release(self: RTCDataChannel) void {
        self.handle.release();
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: RTCDataChannel) bool {
        return self.handle.isNull();
    }

    /// Returns `true` if `self` and `other` reference the same JS object.
    pub fn eql(self: RTCDataChannel, other: anytype) bool {
        const other_h: webapi.Handle = switch (@TypeOf(other)) {
            RTCDataChannel => other.handle,
            webapi.Handle => other,
            else => other.handle,
        };
        return self.handle.eql(other_h);
    }

    /// Transmits `data` over the data channel as a `Uint8Array` view.
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCDataChannel/send
    pub fn send(self: RTCDataChannel, data: []const u8) void {
        const view = webapi.Uint8Array.viewOf(data);
        defer view.release();
        self.handle.call("send", .{view.handle}, void);
    }

    /// Closes the `RTCDataChannel`.
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCDataChannel/close
    pub fn close(self: RTCDataChannel) void {
        self.handle.call("close", .{}, void);
    }

    /// Sets `dataChannel.binaryType` (e.g. `"arraybuffer"` or `"blob"`).
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCDataChannel/binaryType
    pub fn setBinaryType(self: RTCDataChannel, binary_type: []const u8) void {
        const bt_s = zjb.string(binary_type);
        defer bt_s.release();
        self.handle.set("binaryType", bt_s);
    }

    /// Returns an owned JS string handle for `dataChannel.readyState`.
    /// Caller must `.release()` the returned handle.
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCDataChannel/readyState
    pub fn readyState(self: RTCDataChannel) webapi.Handle {
        return self.handle.get("readyState", webapi.Handle);
    }

    /// Returns `true` if this handle is non-null and `readyState` is `"open"`.
    pub fn isOpen(self: RTCDataChannel) bool {
        if (self.handle.isNull()) return false;
        const rs_h = self.readyState();
        defer rs_h.release();
        var buf: [16]u8 = undefined;
        const s = webapi.String.readHandle(rs_h, &buf);
        return std.mem.eql(u8, s, "open");
    }

    /// Attaches a context-bound listener receiving
    /// `webapi.Event.EventFor(event)`.
    pub fn addEventListener(
        self: RTCDataChannel,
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
        self: RTCDataChannel,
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
};

/// Type-safe wrapper for a browser `RTCSessionDescription`.
/// https://developer.mozilla.org/en-US/docs/Web/API/RTCSessionDescription
pub const RTCSessionDescription = struct {
    handle: webapi.Handle,

    pub const @"null": RTCSessionDescription = .{ .handle = .null };

    /// Wraps a non-null JS `RTCSessionDescription` handle.
    pub fn fromHandle(handle: webapi.Handle) RTCSessionDescription {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Constructs an `RTCSessionDescription` from a JS `RTCSessionDescriptionInit`
    /// object handle. Caller must `.release()` the returned wrapper.
    pub fn init(init_dict: webapi.Handle) RTCSessionDescription {
        return fromHandle(
            zjb.global("RTCSessionDescription").new(.{init_dict}),
        );
    }

    /// Creates an `RTCSessionDescription` from `desc_type` (e.g. `"offer"` or
    /// `"answer"`) and `sdp_str`. Caller must `.release()` the returned wrapper.
    pub fn create(
        desc_type: []const u8,
        sdp_str: []const u8,
    ) RTCSessionDescription {
        const desc = webapi.Object.init();
        defer desc.release();
        desc.setString("type", desc_type);
        desc.setString("sdp", sdp_str);
        return init(desc.handle);
    }

    /// Releases the underlying JS handle.
    pub fn release(self: RTCSessionDescription) void {
        self.handle.release();
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: RTCSessionDescription) bool {
        return self.handle.isNull();
    }

    /// Returns an owned JS string handle for `description.sdp`.
    /// Caller must `.release()` the returned handle.
    pub fn sdp(self: RTCSessionDescription) webapi.Handle {
        return self.handle.get("sdp", webapi.Handle);
    }

    /// Returns an owned JS string handle for `description.type`.
    /// Caller must `.release()` the returned handle.
    pub fn @"type"(self: RTCSessionDescription) webapi.Handle {
        return self.handle.get("type", webapi.Handle);
    }
};

/// Type-safe wrapper for an `RTCIceCandidate`.
/// https://developer.mozilla.org/en-US/docs/Web/API/RTCIceCandidate
pub const RTCIceCandidate = struct {
    handle: webapi.Handle,

    pub const @"null": RTCIceCandidate = .{ .handle = .null };

    /// Wraps a non-null JS `RTCIceCandidate` handle.
    pub fn fromHandle(handle: webapi.Handle) RTCIceCandidate {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Releases the underlying JS handle.
    pub fn release(self: RTCIceCandidate) void {
        self.handle.release();
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: RTCIceCandidate) bool {
        return self.handle.isNull();
    }

    /// Returns an owned JS string handle for `iceCandidate.candidate`.
    /// Caller must `.release()` the returned handle.
    pub fn candidate(self: RTCIceCandidate) webapi.Handle {
        return self.handle.get("candidate", webapi.Handle);
    }
};

/// Type-safe wrapper for a browser `RTCPeerConnection`.
/// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection
pub const RTCPeerConnection = struct {
    handle: webapi.Handle,

    pub const @"null": RTCPeerConnection = .{ .handle = .null };

    /// Wraps a non-null JS `RTCPeerConnection` handle.
    pub fn fromHandle(handle: webapi.Handle) RTCPeerConnection {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Constructs a new `RTCPeerConnection` with `config` (e.g. from
    /// `RTCConfiguration.toHandle()`). Caller must `.release()` the wrapper.
    pub fn init(config: webapi.Handle) RTCPeerConnection {
        return fromHandle(
            zjb.global("RTCPeerConnection").new(.{config}),
        );
    }

    /// Releases the underlying JS handle.
    pub fn release(self: RTCPeerConnection) void {
        self.handle.release();
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: RTCPeerConnection) bool {
        return self.handle.isNull();
    }

    /// Returns `true` if `self` and `other` reference the same JS object.
    pub fn eql(self: RTCPeerConnection, other: anytype) bool {
        const other_h: webapi.Handle = switch (@TypeOf(other)) {
            RTCPeerConnection => other.handle,
            webapi.Handle => other,
            else => other.handle,
        };
        return self.handle.eql(other_h);
    }

    /// Closes the `RTCPeerConnection` and terminates all active media/data
    /// transports.
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/close
    pub fn close(self: RTCPeerConnection) void {
        self.handle.call("close", .{}, void);
    }

    /// Creates a new `RTCDataChannel` with `label` over this peer connection.
    /// Caller must `.release()` the returned `RTCDataChannel`.
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/createDataChannel
    pub fn createDataChannel(
        self: RTCPeerConnection,
        label: []const u8,
    ) RTCDataChannel {
        const label_s = zjb.string(label);
        defer label_s.release();
        return RTCDataChannel.fromHandle(
            self.handle.call("createDataChannel", .{label_s}, webapi.Handle),
        );
    }

    /// Creates an SDP offer and invokes `on_ok` with a borrowed
    /// `RTCSessionDescription` (or `on_err` on rejection).
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/createOffer
    pub inline fn createOffer(
        self: RTCPeerConnection,
        comptime Context: type,
        ctx: *Context,
        comptime on_ok: ?*const fn (*Context, RTCSessionDescription) void,
        comptime on_err: ?*const fn (*Context, webapi.Handle) void,
    ) void {
        self.callPromiseMethod(
            "createOffer",
            .{},
            RTCSessionDescription,
            false,
            Context,
            ctx,
            on_ok,
            on_err,
        );
    }

    /// Like `createOffer`, but the callback owns the `RTCSessionDescription`
    /// (or rejection `webapi.Handle`) and must `.release()` it.
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/createOffer
    pub inline fn createOfferOwned(
        self: RTCPeerConnection,
        comptime Context: type,
        ctx: *Context,
        comptime on_ok: ?*const fn (*Context, RTCSessionDescription) void,
        comptime on_err: ?*const fn (*Context, webapi.Handle) void,
    ) void {
        self.callPromiseMethod(
            "createOffer",
            .{},
            RTCSessionDescription,
            true,
            Context,
            ctx,
            on_ok,
            on_err,
        );
    }

    /// Creates an SDP answer and invokes `on_ok` with a borrowed
    /// `RTCSessionDescription` (or `on_err` on rejection).
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/createAnswer
    pub inline fn createAnswer(
        self: RTCPeerConnection,
        comptime Context: type,
        ctx: *Context,
        comptime on_ok: ?*const fn (*Context, RTCSessionDescription) void,
        comptime on_err: ?*const fn (*Context, webapi.Handle) void,
    ) void {
        self.callPromiseMethod(
            "createAnswer",
            .{},
            RTCSessionDescription,
            false,
            Context,
            ctx,
            on_ok,
            on_err,
        );
    }

    /// Like `createAnswer`, but the callback owns the `RTCSessionDescription`
    /// (or rejection `webapi.Handle`) and must `.release()` it.
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/createAnswer
    pub inline fn createAnswerOwned(
        self: RTCPeerConnection,
        comptime Context: type,
        ctx: *Context,
        comptime on_ok: ?*const fn (*Context, RTCSessionDescription) void,
        comptime on_err: ?*const fn (*Context, webapi.Handle) void,
    ) void {
        self.callPromiseMethod(
            "createAnswer",
            .{},
            RTCSessionDescription,
            true,
            Context,
            ctx,
            on_ok,
            on_err,
        );
    }

    /// Sets the local session description and invokes `on_ok` when applied
    /// (or `on_err` on rejection).
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/setLocalDescription
    pub inline fn setLocalDescription(
        self: RTCPeerConnection,
        desc: RTCSessionDescription,
        comptime Context: type,
        ctx: *Context,
        comptime on_ok: ?*const fn (*Context) void,
        comptime on_err: ?*const fn (*Context, webapi.Handle) void,
    ) void {
        self.callPromiseMethod(
            "setLocalDescription",
            .{desc.handle},
            void,
            false,
            Context,
            ctx,
            on_ok,
            on_err,
        );
    }

    /// Like `setLocalDescription`, but `on_err` owns the rejection `webapi.Handle`
    /// and must `.release()` it.
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/setLocalDescription
    pub inline fn setLocalDescriptionOwned(
        self: RTCPeerConnection,
        desc: RTCSessionDescription,
        comptime Context: type,
        ctx: *Context,
        comptime on_ok: ?*const fn (*Context) void,
        comptime on_err: ?*const fn (*Context, webapi.Handle) void,
    ) void {
        self.callPromiseMethod(
            "setLocalDescription",
            .{desc.handle},
            void,
            true,
            Context,
            ctx,
            on_ok,
            on_err,
        );
    }

    /// Sets the remote session description and invokes `on_ok` when applied
    /// (or `on_err` on rejection).
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/setRemoteDescription
    pub inline fn setRemoteDescription(
        self: RTCPeerConnection,
        desc: RTCSessionDescription,
        comptime Context: type,
        ctx: *Context,
        comptime on_ok: ?*const fn (*Context) void,
        comptime on_err: ?*const fn (*Context, webapi.Handle) void,
    ) void {
        self.callPromiseMethod(
            "setRemoteDescription",
            .{desc.handle},
            void,
            false,
            Context,
            ctx,
            on_ok,
            on_err,
        );
    }

    /// Like `setRemoteDescription`, but `on_err` owns the rejection
    /// `webapi.Handle` and must `.release()` it.
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/setRemoteDescription
    pub inline fn setRemoteDescriptionOwned(
        self: RTCPeerConnection,
        desc: RTCSessionDescription,
        comptime Context: type,
        ctx: *Context,
        comptime on_ok: ?*const fn (*Context) void,
        comptime on_err: ?*const fn (*Context, webapi.Handle) void,
    ) void {
        self.callPromiseMethod(
            "setRemoteDescription",
            .{desc.handle},
            void,
            true,
            Context,
            ctx,
            on_ok,
            on_err,
        );
    }

    inline fn callPromiseMethod(
        self: RTCPeerConnection,
        comptime method: []const u8,
        args: anytype,
        comptime ResType: type,
        comptime owned: bool,
        comptime Context: type,
        ctx: *Context,
        comptime on_ok: ?*const webapi.Promise.Typed(ResType).OkFn(Context),
        comptime on_err: ?*const fn (*Context, webapi.Handle) void,
    ) void {
        std.debug.assert(!self.handle.isNull());
        std.debug.assert(@backingInt(self.handle) != 0);
        const p_h = self.handle.call(method, args, webapi.Handle);
        const p = webapi.Promise.Typed(ResType).fromHandle(p_h);
        defer p.release();
        if (on_ok != null or on_err != null) {
            if (owned) {
                p.thenFnOwned(Context, ctx, on_ok, on_err);
            } else {
                p.thenFn(Context, ctx, on_ok, on_err);
            }
        }
    }

    /// Returns the aggregate connection state (`peerConnection.connectionState`).
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/connectionState
    pub fn connectionState(self: RTCPeerConnection) ConnectionState {
        if (self.handle.isNull()) return .unknown;
        const h = self.handle.get("connectionState", webapi.Handle);
        if (h.isNull()) return .unknown;
        defer h.release();
        var buf: [32]u8 = undefined;
        const s = webapi.String.readHandle(h, &buf);
        return ConnectionState.fromString(s);
    }

    /// Returns the ICE connection state (`peerConnection.iceConnectionState`).
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/iceConnectionState
    pub fn iceConnectionState(self: RTCPeerConnection) IceConnectionState {
        if (self.handle.isNull()) return .unknown;
        const h = self.handle.get("iceConnectionState", webapi.Handle);
        if (h.isNull()) return .unknown;
        defer h.release();
        var buf: [32]u8 = undefined;
        const s = webapi.String.readHandle(h, &buf);
        return IceConnectionState.fromString(s);
    }

    /// Returns the SDP signaling state (`peerConnection.signalingState`).
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/signalingState
    pub fn signalingState(self: RTCPeerConnection) SignalingState {
        if (self.handle.isNull()) return .unknown;
        const h = self.handle.get("signalingState", webapi.Handle);
        if (h.isNull()) return .unknown;
        defer h.release();
        var buf: [32]u8 = undefined;
        const s = webapi.String.readHandle(h, &buf);
        return SignalingState.fromString(s);
    }

    /// Returns the ICE candidate gathering state
    /// (`peerConnection.iceGatheringState`).
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/iceGatheringState
    pub fn iceGatheringState(self: RTCPeerConnection) IceGatheringState {
        if (self.handle.isNull()) return .unknown;
        const h = self.handle.get("iceGatheringState", webapi.Handle);
        if (h.isNull()) return .unknown;
        defer h.release();
        var buf: [32]u8 = undefined;
        const s = webapi.String.readHandle(h, &buf);
        return IceGatheringState.fromString(s);
    }

    /// Returns an owned `RTCSessionDescription` for `localDescription` (or
    /// `.null` if unset). Caller must `.release()` when non-null.
    /// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/localDescription
    pub fn localDescription(self: RTCPeerConnection) RTCSessionDescription {
        const h = self.handle.get("localDescription", webapi.Handle);
        if (h.isNull()) return .null;
        return RTCSessionDescription.fromHandle(h);
    }

    /// Attaches a context-bound listener receiving
    /// `webapi.Event.EventFor(event)`.
    pub fn addEventListener(
        self: RTCPeerConnection,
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
        self: RTCPeerConnection,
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
};

/// Aggregate connection state of all ICE and DTLS transports in an
/// `RTCPeerConnection`.
/// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/connectionState
pub const ConnectionState = enum {
    new,
    connecting,
    connected,
    disconnected,
    failed,
    closed,
    unknown,

    /// Parses a WebRTC `RTCPeerConnectionState` string, returning `.unknown` if
    /// unrecognized.
    pub fn fromString(str: []const u8) ConnectionState {
        inline for (comptime std.enums.values(ConnectionState)) |v| {
            if (std.mem.eql(u8, str, @tagName(v))) return v;
        }
        return .unknown;
    }
};

/// State of the ICE agent associated with an `RTCPeerConnection`.
/// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/iceConnectionState
pub const IceConnectionState = enum {
    new,
    checking,
    connected,
    completed,
    disconnected,
    failed,
    closed,
    unknown,

    /// Parses a WebRTC `RTCIceConnectionState` string, returning `.unknown` if
    /// unrecognized.
    pub fn fromString(str: []const u8) IceConnectionState {
        inline for (comptime std.enums.values(IceConnectionState)) |v| {
            if (std.mem.eql(u8, str, @tagName(v))) return v;
        }
        return .unknown;
    }
};

/// Aggregate signaling state of an `RTCPeerConnection`.
/// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/signalingState
pub const SignalingState = enum {
    stable,
    @"have-local-offer",
    @"have-remote-offer",
    @"have-local-pranswer",
    @"have-remote-pranswer",
    closed,
    unknown,

    /// Parses a WebRTC `RTCSignalingState` string, returning `.unknown` if
    /// unrecognized.
    pub fn fromString(str: []const u8) SignalingState {
        inline for (comptime std.enums.values(SignalingState)) |v| {
            if (std.mem.eql(u8, str, @tagName(v))) return v;
        }
        return .unknown;
    }
};

/// State of the ICE gathering process on an `RTCPeerConnection`.
/// https://developer.mozilla.org/en-US/docs/Web/API/RTCPeerConnection/iceGatheringState
pub const IceGatheringState = enum {
    new,
    gathering,
    complete,
    unknown,

    /// Parses a WebRTC `RTCIceGatheringState` string, returning `.unknown` if
    /// unrecognized.
    pub fn fromString(str: []const u8) IceGatheringState {
        inline for (comptime std.enums.values(IceGatheringState)) |v| {
            if (std.mem.eql(u8, str, @tagName(v))) return v;
        }
        return .unknown;
    }
};
