//! Generic and concrete type-safe wrappers for JavaScript `TypedArray` views
//! (`Int8Array`, `Uint8ClampedArray`, `Int16Array`, `Uint16Array`,
//! `Int32Array`, `Uint32Array`, `Float32Array`, `Float64Array`,
//! `BigInt64Array`, and `BigUint64Array`).
//! https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/TypedArray

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const zjb = webapi.zjb;

// Concrete TypedArray types
/// JavaScript `Int8Array` wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Int8Array
pub const Int8Array = TypedArray(i8, "Int8Array");
/// JavaScript `Uint8ClampedArray` wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Uint8ClampedArray
pub const Uint8ClampedArray = TypedArray(u8, "Uint8ClampedArray");
/// JavaScript `Int16Array` wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Int16Array
pub const Int16Array = TypedArray(i16, "Int16Array");
/// JavaScript `Uint16Array` wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Uint16Array
pub const Uint16Array = TypedArray(u16, "Uint16Array");
/// JavaScript `Int32Array` wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Int32Array
pub const Int32Array = TypedArray(i32, "Int32Array");
/// JavaScript `Uint32Array` wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Uint32Array
pub const Uint32Array = TypedArray(u32, "Uint32Array");
/// JavaScript `Float32Array` wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Float32Array
pub const Float32Array = TypedArray(f32, "Float32Array");
/// JavaScript `Float64Array` wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Float64Array
pub const Float64Array = TypedArray(f64, "Float64Array");
/// JavaScript `BigInt64Array` wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/BigInt64Array
pub const BigInt64Array = TypedArray(i64, "BigInt64Array");
/// JavaScript `BigUint64Array` wrapper.
/// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/BigUint64Array
pub const BigUint64Array = TypedArray(u64, "BigUint64Array");

// Generic constructor
/// Returns a handle-backed wrapper struct for the JavaScript typed array
/// `js_name` storing elements of type `Elem`.
pub fn TypedArray(comptime Elem: type, comptime js_name: []const u8) type {
    return struct {
        const Self = @This();
        /// Element type stored in this typed array.
        pub const Element = Elem;
        /// JavaScript global constructor name.
        pub const name = js_name;

        handle: webapi.Handle,
        pub const @"null": Self = .{ .handle = .null };

        /// Allocates a new zero-initialized typed array of `count` elements.
        /// Caller must `.release()`.
        pub fn init(count: usize) Self {
            std.debug.assert(count <= max_byte_len / @sizeOf(Elem));
            const h = zjb.global(js_name).new(.{
                @as(f64, @floatFromInt(count)),
            });
            std.debug.assert(!h.isNull());
            std.debug.assert(@backingInt(h) != 0);
            return fromHandle(h);
        }

        /// Returns `true` if `js_name` is available in the global scope.
        pub fn isSupported() bool {
            const cls = zjb.ConstHandle.global.get(js_name, webapi.Handle);
            defer cls.release();
            return !cls.isNull();
        }

        /// Wraps a non-null JavaScript typed array handle.
        pub fn fromHandle(handle: webapi.Handle) Self {
            std.debug.assert(!handle.isNull());
            std.debug.assert(@backingInt(handle) != 0);
            return .{ .handle = handle };
        }

        /// Allocates a standalone JS typed array copied from `data` (safe
        /// across WASM memory growth). Caller must `.release()`.
        pub fn fromSlice(data: []const Elem) Self {
            std.debug.assert(@intFromPtr(data.ptr) != 0 or data.len == 0);
            const arr = init(data.len);
            if (data.len > 0) {
                arr.setSlice(data);
            }
            return arr;
        }

        /// Creates a temporary zero-copy JS typed array view directly over
        /// `data` in WASM linear memory. Valid only synchronously until linear
        /// memory grows. Caller must `.release()`.
        pub fn viewOf(data: []const Elem) Self {
            std.debug.assert(@intFromPtr(data.ptr) != 0 or data.len == 0);
            if (comptime std.mem.eql(u8, js_name, "Int8Array")) {
                return fromHandle(zjb.i8ArrayView(data));
            }
            if (comptime std.mem.eql(u8, js_name, "Uint8ClampedArray")) {
                return fromHandle(zjb.u8ClampedArrayView(data));
            }
            const dv = zjb.dataView(data);
            defer dv.release();
            const buf_h = dv.get("buffer", webapi.Handle);
            defer buf_h.release();
            const byte_off = dv.get("byteOffset", f64);
            const h = zjb.global(js_name).new(.{
                buf_h,
                byte_off,
                @as(f64, @floatFromInt(data.len)),
            });
            return fromHandle(h);
        }

        /// Constructs a typed array view over `buffer_h`. Caller must
        /// `.release()`.
        pub fn fromArrayBuffer(buffer_h: webapi.Handle) Self {
            std.debug.assert(!buffer_h.isNull());
            return fromHandle(zjb.global(js_name).new(.{buffer_h}));
        }

        /// Constructs a typed array view over `buffer_h` starting at
        /// `byte_offset`. Caller must `.release()`.
        pub fn fromArrayBufferOffset(
            buffer_h: webapi.Handle,
            byte_offset: usize,
        ) Self {
            std.debug.assert(!buffer_h.isNull());
            return fromHandle(zjb.global(js_name).new(.{
                buffer_h,
                @as(f64, @floatFromInt(byte_offset)),
            }));
        }

        /// Constructs a typed array view over `count` elements of `buffer_h`
        /// starting at `byte_offset`. Caller must `.release()`.
        pub fn fromArrayBufferSlice(
            buffer_h: webapi.Handle,
            byte_offset: usize,
            count: usize,
        ) Self {
            std.debug.assert(!buffer_h.isNull());
            return fromHandle(zjb.global(js_name).new(.{
                buffer_h,
                @as(f64, @floatFromInt(byte_offset)),
                @as(f64, @floatFromInt(count)),
            }));
        }

        /// Returns `true` if the underlying JS handle is null or undefined.
        pub fn isNull(self: Self) bool {
            return self.handle.isNull();
        }

        /// Releases the underlying JS handle.
        pub fn release(self: Self) void {
            self.handle.release();
        }

        /// Returns the number of elements (`typedArray.length`).
        pub fn len(self: Self) usize {
            return readUsizeProp(self.handle, "length");
        }

        /// Returns the byte length (`typedArray.byteLength`).
        pub fn byteLength(self: Self) usize {
            return readUsizeProp(self.handle, "byteLength");
        }

        /// Returns the byte offset into the underlying `ArrayBuffer`.
        pub fn byteOffset(self: Self) usize {
            return readUsizeProp(self.handle, "byteOffset");
        }

        /// Returns an owned JS handle to the underlying `ArrayBuffer`.
        /// Caller must `.release()`.
        pub fn buffer(self: Self) webapi.Handle {
            std.debug.assert(!self.handle.isNull());
            return self.handle.get("buffer", webapi.Handle);
        }

        /// Copies elements from JS array or typed-array handle `src` at
        /// element offset 0.
        pub fn set(self: Self, src: webapi.Handle) void {
            std.debug.assert(!self.handle.isNull());
            std.debug.assert(!src.isNull());
            self.handle.call("set", .{src}, void);
        }

        /// Copies elements from JS array or typed-array handle `src` starting
        /// at element `offset`.
        pub fn setWithOffset(self: Self, src: webapi.Handle, offset: usize) void {
            std.debug.assert(!self.handle.isNull());
            std.debug.assert(!src.isNull());
            self.handle.call(
                "set",
                .{ src, @as(f64, @floatFromInt(offset)) },
                void,
            );
        }

        /// Copies `src` elements from Zig memory into `self` at offset 0.
        pub fn setSlice(self: Self, src: []const Elem) void {
            std.debug.assert(!self.handle.isNull());
            if (src.len == 0) return;
            const src_view = viewOf(src);
            defer src_view.release();
            self.set(src_view.handle);
        }

        /// Copies elements from `self` into `dst`.
        pub fn copyTo(self: Self, dst: []Elem) void {
            std.debug.assert(!self.handle.isNull());
            if (dst.len == 0) return;
            const dst_view = viewOf(dst);
            defer dst_view.release();
            dst_view.set(self.handle);
        }

        /// Returns the element at `index` (`typedArray[index]`).
        pub fn indexGet(self: Self, index: usize) Elem {
            std.debug.assert(!self.handle.isNull());
            const idx_f: f64 = @floatFromInt(index);
            return switch (Elem) {
                i8 => @truncate(self.handle.indexGet(idx_f, i32)),
                u8 => @intCast(self.handle.indexGet(idx_f, i32) & 0xFF),
                i16 => @truncate(self.handle.indexGet(idx_f, i32)),
                u16 => @intCast(self.handle.indexGet(idx_f, i32) & 0xFFFF),
                i32 => self.handle.indexGet(idx_f, i32),
                u32 => @intFromFloat(self.handle.indexGet(idx_f, f64)),
                f32 => self.handle.indexGet(idx_f, f32),
                f64 => self.handle.indexGet(idx_f, f64),
                i64 => self.handle.indexGet(idx_f, i64),
                u64 => blk: {
                    const signed = self.handle.indexGet(idx_f, i64);
                    break :blk @bitCast(signed);
                },
                else => @compileError("unsupported TypedArray element type"),
            };
        }

        /// Writes `value` at `index` (`typedArray[index] = value`).
        pub fn indexSet(self: Self, index: usize, value: Elem) void {
            std.debug.assert(!self.handle.isNull());
            const idx_f: f64 = @floatFromInt(index);
            switch (Elem) {
                i8, u8, i16, u16, i32 => self.handle.indexSet(
                    idx_f,
                    @as(i32, value),
                ),
                u32 => self.handle.indexSet(idx_f, @as(f64, @floatFromInt(value))),
                f32, f64, i64 => self.handle.indexSet(idx_f, value),
                u64 => {
                    const signed: i64 = @bitCast(value);
                    const bi = zjb.global("BigInt").call(
                        "asUintN",
                        .{ @as(i32, 64), signed },
                        webapi.Handle,
                    );
                    defer bi.release();
                    self.handle.indexSet(idx_f, bi);
                },
                else => @compileError("unsupported TypedArray element type"),
            }
        }

        /// Returns the first index of `value` in `self`, or `null` if absent.
        pub fn indexOf(self: Self, value: Elem) ?usize {
            std.debug.assert(!self.handle.isNull());
            const idx: i32 = switch (Elem) {
                i8, u8, i16, u16, i32 => self.handle.call(
                    "indexOf",
                    .{@as(i32, value)},
                    i32,
                ),
                u32 => self.handle.call(
                    "indexOf",
                    .{@as(f64, @floatFromInt(value))},
                    i32,
                ),
                f32, f64, i64 => self.handle.call("indexOf", .{value}, i32),
                u64 => blk: {
                    const signed: i64 = @bitCast(value);
                    const bi = zjb.global("BigInt").call(
                        "asUintN",
                        .{ @as(i32, 64), signed },
                        webapi.Handle,
                    );
                    defer bi.release();
                    break :blk self.handle.call("indexOf", .{bi}, i32);
                },
                else => @compileError("unsupported TypedArray element type"),
            };
            return if (idx >= 0) @intCast(idx) else null;
        }

        /// Fills elements in `[start, end)` with `value`.
        pub fn fill(self: Self, value: Elem, start: ?usize, end: ?usize) void {
            std.debug.assert(!self.handle.isNull());
            const s: f64 = if (start) |st| @floatFromInt(st) else 0.0;
            const e: f64 = if (end) |en|
                @floatFromInt(en)
            else
                @floatFromInt(self.len());
            switch (Elem) {
                i8, u8, i16, u16, i32 => self.handle.call(
                    "fill",
                    .{ @as(i32, value), s, e },
                    void,
                ),
                u32 => self.handle.call(
                    "fill",
                    .{ @as(f64, @floatFromInt(value)), s, e },
                    void,
                ),
                f32, f64, i64 => self.handle.call(
                    "fill",
                    .{ value, s, e },
                    void,
                ),
                u64 => {
                    const signed: i64 = @bitCast(value);
                    const bi = zjb.global("BigInt").call(
                        "asUintN",
                        .{ @as(i32, 64), signed },
                        webapi.Handle,
                    );
                    defer bi.release();
                    self.handle.call("fill", .{ bi, s, e }, void);
                },
                else => @compileError("unsupported TypedArray element type"),
            }
        }

        /// Returns a new view sharing the same `ArrayBuffer` over
        /// `[start, end)`. Caller must `.release()`.
        pub fn subarray(self: Self, start: usize, end: ?usize) Self {
            std.debug.assert(!self.handle.isNull());
            const h = if (end) |e|
                self.handle.call(
                    "subarray",
                    .{ @as(f64, @floatFromInt(start)), @as(f64, @floatFromInt(e)) },
                    webapi.Handle,
                )
            else
                self.handle.call(
                    "subarray",
                    .{@as(f64, @floatFromInt(start))},
                    webapi.Handle,
                );
            return fromHandle(h);
        }

        /// Returns a new typed array copying `[start, end)` into a new
        /// `ArrayBuffer`. Caller must `.release()`.
        pub fn slice(self: Self, start: usize, end: ?usize) Self {
            std.debug.assert(!self.handle.isNull());
            const h = if (end) |e|
                self.handle.call(
                    "slice",
                    .{ @as(f64, @floatFromInt(start)), @as(f64, @floatFromInt(e)) },
                    webapi.Handle,
                )
            else
                self.handle.call(
                    "slice",
                    .{@as(f64, @floatFromInt(start))},
                    webapi.Handle,
                );
            return fromHandle(h);
        }
    };
}

// Private declarations
const max_byte_len: usize = 1024 * 1024 * 512;

fn readUsizeProp(h: webapi.Handle, comptime prop: []const u8) usize {
    std.debug.assert(!h.isNull());
    std.debug.assert(@backingInt(h) != 0);
    const raw = h.get(prop, f64);
    if (raw > 0.0 and raw < 9.0e15) {
        return @intFromFloat(raw);
    }
    return 0;
}
