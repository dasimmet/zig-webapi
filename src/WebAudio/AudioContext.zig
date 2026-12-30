//! Real-time audio context for decoding and playing `AudioBuffer` assets.
//! https://developer.mozilla.org/en-US/docs/Web/API/AudioContext

// Imports
const std = @import("std");
const webapi = @import("../webapi.zig");
const WebAudio = @import("../WebAudio.zig");

// Shortcuts on imports
const AudioContext = @This();
const AnalyserNode = WebAudio.AnalyserNode;
const AudioBuffer = WebAudio.AudioBuffer;
const AudioBufferSourceNode = WebAudio.AudioBufferSourceNode;
const AudioDestinationNode = WebAudio.AudioDestinationNode;
const ContextState = WebAudio.ContextState;
const MediaStream = webapi.MediaStream;
const MediaStreamAudioSourceNode = WebAudio.MediaStreamAudioSourceNode;
const Promise = webapi.Promise;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": AudioContext = .{ .handle = .null };

// init
/// Constructs a new `AudioContext`.
/// https://developer.mozilla.org/en-US/docs/Web/API/AudioContext/AudioContext
pub fn init() AudioContext {
    const h = zjb.global("AudioContext").new(.{});
    return fromHandle(h);
}

// Public functions
/// Returns `true` if `AudioContext` is available in the current global scope.
pub fn isSupported() bool {
    const cls = zjb.ConstHandle.global.get("AudioContext", webapi.Handle);
    defer cls.release();
    return !cls.isNull();
}

/// Wraps a non-null JS `AudioContext` handle.
pub fn fromHandle(handle: webapi.Handle) AudioContext {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: AudioContext) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: AudioContext) void {
    self.handle.release();
}

/// Returns the current playback state (`suspended`, `running`, `closed`).
/// https://developer.mozilla.org/en-US/docs/Web/API/BaseAudioContext/state
pub fn state(self: AudioContext) ContextState {
    std.debug.assert(!self.handle.isNull());
    const s_h = self.handle.get("state", webapi.Handle);
    defer s_h.release();
    var buf: [32]u8 = undefined;
    return std.meta.stringToEnum(
        ContextState,
        webapi.String.readHandle(s_h, &buf),
    ) orelse .suspended;
}

/// Resumes progression of time in a suspended `AudioContext`.
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/AudioContext/resume
pub fn @"resume"(self: AudioContext) Promise.Typed(void) {
    std.debug.assert(!self.handle.isNull());
    return .fromHandle(self.handle.call("resume", .{}, webapi.Handle));
}

/// Suspends progression of time in the `AudioContext`, releasing audio hardware access.
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/AudioContext/suspend
pub fn @"suspend"(self: AudioContext) Promise.Typed(void) {
    std.debug.assert(!self.handle.isNull());
    return .fromHandle(self.handle.call("suspend", .{}, webapi.Handle));
}

/// Closes the `AudioContext`, releasing any system audio resources it uses.
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/AudioContext/close
pub fn close(self: AudioContext) Promise.Typed(void) {
    std.debug.assert(!self.handle.isNull());
    return .fromHandle(self.handle.call("close", .{}, webapi.Handle));
}

/// Returns the context sample rate in samples per second (Hz).
/// https://developer.mozilla.org/en-US/docs/Web/API/BaseAudioContext/sampleRate
pub fn sampleRate(self: AudioContext) f32 {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("sampleRate", f32);
}

/// Returns an owned wrapper for the context's final `AudioDestinationNode`.
/// Caller must call `.release()` when done.
/// https://developer.mozilla.org/en-US/docs/Web/API/BaseAudioContext/destination
pub fn destination(self: AudioContext) AudioDestinationNode {
    std.debug.assert(!self.handle.isNull());
    const dest_h = self.handle.get("destination", webapi.Handle);
    std.debug.assert(!dest_h.isNull());
    return AudioDestinationNode.fromHandle(dest_h);
}

/// Creates an empty `AudioBuffer`. Caller must `.release()` when done.
/// https://developer.mozilla.org/en-US/docs/Web/API/BaseAudioContext/createBuffer
pub fn createBuffer(
    self: AudioContext,
    number_of_channels: u32,
    length: u32,
    sample_rate: f32,
) AudioBuffer {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(number_of_channels > 0);
    std.debug.assert(length > 0);
    std.debug.assert(sample_rate > 0.0);
    return AudioBuffer.fromHandle(self.handle.call(
        "createBuffer",
        .{
            @as(i32, @intCast(number_of_channels)),
            @as(i32, @intCast(length)),
            sample_rate,
        },
        webapi.Handle,
    ));
}

/// Creates an `AudioBufferSourceNode`. Caller must `.release()` when done.
/// https://developer.mozilla.org/en-US/docs/Web/API/BaseAudioContext/createBufferSource
pub fn createBufferSource(self: AudioContext) AudioBufferSourceNode {
    std.debug.assert(!self.handle.isNull());
    return AudioBufferSourceNode.fromHandle(
        self.handle.call("createBufferSource", .{}, webapi.Handle),
    );
}

/// Creates a `MediaStreamAudioSourceNode` reading audio from `stream` (e.g. a
/// microphone `MediaStream` returned by `MediaDevices.getUserMedia`).
/// Caller must `.release()` when done.
/// https://developer.mozilla.org/en-US/docs/Web/API/AudioContext/createMediaStreamSource
pub fn createMediaStreamSource(
    self: AudioContext,
    stream: MediaStream,
) MediaStreamAudioSourceNode {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!stream.isNull());
    return MediaStreamAudioSourceNode.fromHandle(
        self.handle.call("createMediaStreamSource", .{stream.handle}, webapi.Handle),
    );
}

/// Creates an `AnalyserNode` for real-time time-domain waveform and FFT
/// frequency inspection. Caller must `.release()` when done.
/// https://developer.mozilla.org/en-US/docs/Web/API/BaseAudioContext/createAnalyser
pub fn createAnalyser(self: AudioContext) AnalyserNode {
    std.debug.assert(!self.handle.isNull());
    return AnalyserNode.fromHandle(
        self.handle.call("createAnalyser", .{}, webapi.Handle),
    );
}

/// Asynchronously decodes encoded audio data from a JS `ArrayBuffer` handle.
/// Caller must `.release()` the returned `Promise`.
/// https://developer.mozilla.org/en-US/docs/Web/API/BaseAudioContext/decodeAudioData
pub fn decodeAudioData(
    self: AudioContext,
    array_buffer: webapi.Handle,
) Promise.Typed(AudioBuffer) {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!array_buffer.isNull());
    const p = self.handle.call("decodeAudioData", .{array_buffer}, webapi.Handle);
    return .fromHandle(p);
}
