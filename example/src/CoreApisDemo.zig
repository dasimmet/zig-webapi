//! Interactive demo covering ECMAScript built-ins (`JSON`, `Map`, `Set`,
//! `TypedArray`s, `Math`, `Proxy`, `Promise.all`/`any`), `DOMParser`,
//! `atob`/`btoa`, `Screen`, `StorageManager`, `LockManager`,
//! `removeEventListener`, and `WebAssembly.compileStreaming`.

// Imports
const std = @import("std");
const webapi = @import("webapi");

// Shortcuts on imports
const CoreApisDemo = @This();
const dom = webapi.dom;
const Event = webapi.Event;
const zjb = webapi.zjb;

// File-level struct members
allocator: std.mem.Allocator,
removable_listener: zjb.Handle = .null,
removable_hits: u32 = 0,
log_writer: std.Io.Writer.Allocating,

// deinit
/// Releases any retained listener handle and output buffer.
pub fn deinit(self: *CoreApisDemo) void {
    if (!self.removable_listener.isNull()) {
        self.removable_listener.release();
        self.removable_listener = .null;
    }
    self.log_writer.deinit();
}

// Public functions
/// Attaches listeners for the ECMAScript & Web API showcase panel.
pub fn bind(self: *CoreApisDemo) void {
    const doc = dom.document();
    if (doc.getElementById("btn-core-run")) |btn| {
        defer btn.release();
        btn.addEventListener("click", CoreApisDemo, self, onRunClick);
    }
    if (doc.getElementById("btn-core-toggle-listener")) |btn| {
        defer btn.release();
        btn.addEventListener("click", CoreApisDemo, self, onToggleListenerClick);
    }
    if (doc.getElementById("btn-core-wasm-stream")) |btn| {
        defer btn.release();
        btn.addEventListener("click", CoreApisDemo, self, onWasmStreamClick);
    }
}

// Private declarations
fn onRunClick(self: *CoreApisDemo, _: Event.PointerEvent) void {
    self.log_writer.clearRetainingCapacity();
    const w = &self.log_writer.writer;

    // JSON parse / stringifyWriter
    if (webapi.JSON.tryParse("{\"lang\":\"zig\",\"ver\":17}")) |parsed| {
        defer parsed.release();
        webapi.JSON.stringifyWriter(parsed, w) catch {};
        w.writeAll("\n") catch {};
    }

    // Map & Set
    const map = webapi.Map.init();
    defer map.release();
    map.setString("answer", @as(i32, 42));
    const set = webapi.Set.init();
    defer set.release();
    set.addString("alpha");
    set.addString("beta");
    set.addString("alpha");
    w.print("Map size={d}, has('answer')={}, Set size={d}\n", .{
        map.size(),
        map.hasString("answer"),
        set.size(),
    }) catch {};

    // TypedArrays
    const i8a = webapi.Int8Array.fromSlice(&.{ -8, 0, 8 });
    defer i8a.release();
    const u8c = webapi.Uint8ClampedArray.fromSlice(&.{ 0, 128, 255 });
    defer u8c.release();
    const i16a = webapi.Int16Array.fromSlice(&.{ -16, 16 });
    defer i16a.release();
    const u16a = webapi.Uint16Array.fromSlice(&.{ 1, 65535 });
    defer u16a.release();
    const i32a = webapi.Int32Array.fromSlice(&.{ -32, 32 });
    defer i32a.release();
    const u32a = webapi.Uint32Array.fromSlice(&.{ 0, 4_000_000_000 });
    defer u32a.release();
    const f32a = webapi.Float32Array.fromSlice(&.{ 1.5, 2.5 });
    defer f32a.release();
    const f64a = webapi.Float64Array.fromSlice(&.{webapi.Math.PI});
    defer f64a.release();
    const bi64a = webapi.BigInt64Array.fromSlice(&.{-64});
    defer bi64a.release();
    const bu64a = webapi.BigUint64Array.fromSlice(&.{64});
    defer bu64a.release();
    w.print(
        "TypedArrays: i8[0]={d} u8c[1]={d} i16[1]={d} u16[1]={d} " ++
            "i32[0]={d} u32[1]={d} f32[1]={d:.1} f64[0]={d:.4} " ++
            "bi64[0]={d} bu64[0]={d}\n",
        .{
            i8a.indexGet(0),
            u8c.indexGet(1),
            i16a.indexGet(1),
            u16a.indexGet(1),
            i32a.indexGet(0),
            u32a.indexGet(1),
            f32a.indexGet(1),
            f64a.indexGet(0),
            bi64a.indexGet(0),
            bu64a.indexGet(0),
        },
    ) catch {};

    // Math
    w.print("Math: hypot(3,4)={d:.1}, imul(7,6)={d}, clz32(1)={d}\n", .{
        webapi.Math.hypot(3.0, 4.0),
        webapi.Math.imul(7, 6),
        webapi.Math.clz32(1),
    }) catch {};

    // Proxy & Proxy.revocable
    const target = webapi.Object.init();
    defer target.release();
    target.setString("greeting", "hello");
    const proxy = webapi.Proxy.init(target.handle, .{});
    defer proxy.release();
    const rev = webapi.Proxy.revocable(target.handle, .{});
    defer rev.release();
    rev.revoke();
    w.writeAll("Proxy created; revocable proxy revoked.\n") catch {};

    // atob / btoa
    var b64_buf: [64]u8 = undefined;
    var raw_buf: [64]u8 = undefined;
    const encoded = webapi.btoa("zig-webapi", &b64_buf);
    const decoded = webapi.atob(encoded, &raw_buf);
    w.print("btoa/atob: '{s}' -> '{s}'\n", .{ encoded, decoded }) catch {};

    // DOMParser
    const parser = dom.DOMParser.init();
    defer parser.release();
    const parsed_doc = parser.parseFromString(
        "<root><msg>Parsed OK</msg></root>",
        "application/xml",
    );
    defer parsed_doc.release();
    if (parsed_doc.querySelector("msg")) |msg_el| {
        defer msg_el.release();
        const txt_h = msg_el.get("textContent", zjb.Handle);
        defer txt_h.release();
        var msg_buf: [64]u8 = undefined;
        w.print("DOMParser: {s}\n", .{webapi.String.readHandle(txt_h, &msg_buf)}) catch {};
    }

    // Screen
    const win = dom.window();
    const scr = win.screen();
    defer scr.release();
    var ori_buf: [64]u8 = undefined;
    w.print("Screen: {d}x{d} (avail {d}x{d}), depth={d}, ori={s}\n", .{
        scr.width(),
        scr.height(),
        scr.availWidth(),
        scr.availHeight(),
        scr.colorDepth(),
        scr.orientationType(&ori_buf),
    }) catch {};

    dom.document().setElemText("core-output", self.log_writer.written());

    // Promise.all & Promise.any
    const p1 = webapi.Promise.resolve(@as(i32, 10));
    defer p1.release();
    const p2 = webapi.Promise.resolve(@as(i32, 20));
    defer p2.release();
    const arr = webapi.Array.init();
    defer arr.release();
    arr.push(p1.handle);
    arr.push(p2.handle);
    const all_p = webapi.Promise.all(arr);
    defer all_p.release();
    all_p.thenFn(CoreApisDemo, self, onPromiseAllOk, null);

    const any_p = webapi.Promise.any(arr);
    defer any_p.release();
    any_p.thenFn(CoreApisDemo, self, onPromiseAnyOk, null);

    // StorageManager & LockManager
    const nav = win.navigator();
    defer nav.release();
    const sm = nav.storage();
    if (!sm.isNull()) {
        defer sm.release();
        const est_p = sm.estimate();
        defer est_p.release();
        est_p.thenFn(CoreApisDemo, self, onStorageEstimate, null);
    }
    const lm = nav.locks();
    if (!lm.isNull()) {
        defer lm.release();
        const lp = lm.request(
            "zig-webapi-demo-lock",
            CoreApisDemo,
            self,
            onLockAcquired,
        );
        lp.release();
    }
}

fn onPromiseAllOk(self: *CoreApisDemo, h: zjb.Handle) void {
    const arr = webapi.Array.fromHandle(h);
    const w = &self.log_writer.writer;
    w.print("Promise.all resolved ({d} items)\n", .{arr.len()}) catch {};
    dom.document().setElemText("core-output", self.log_writer.written());
}

fn onPromiseAnyOk(self: *CoreApisDemo, h: zjb.Handle) void {
    const w = &self.log_writer.writer;
    w.print("Promise.any resolved first={d}\n", .{webapi.js.toNumber(i32, h)}) catch {};
    dom.document().setElemText("core-output", self.log_writer.written());
}

fn onStorageEstimate(
    self: *CoreApisDemo,
    est: dom.StorageManager.Estimate,
) void {
    const w = &self.log_writer.writer;
    w.print("StorageManager: usage={d} B, quota={d} B\n", .{
        est.usage(),
        est.quota(),
    }) catch {};
    dom.document().setElemText("core-output", self.log_writer.written());
}

fn onLockAcquired(self: *CoreApisDemo, _: zjb.Handle) void {
    const w = &self.log_writer.writer;
    w.writeAll("LockManager: acquired 'zig-webapi-demo-lock'\n") catch {};
    dom.document().setElemText("core-output", self.log_writer.written());
}

fn onToggleListenerClick(self: *CoreApisDemo, _: Event.PointerEvent) void {
    const target = dom.document().getElementById("btn-core-fire-removable") orelse return;
    defer target.release();
    if (self.removable_listener.isNull()) {
        self.removable_listener = target.addEventListenerRemovable(
            "click",
            CoreApisDemo,
            self,
            onRemovableClick,
        );
        dom.document().setElemText("btn-core-toggle-listener", "Detach Listener");
        dom.document().setElemText("core-listener-output", "Listener attached.");
    } else {
        target.removeEventListener("click", self.removable_listener);
        self.removable_listener.release();
        self.removable_listener = .null;
        dom.document().setElemText("btn-core-toggle-listener", "Attach Listener");
        dom.document().setElemText("core-listener-output", "Listener removed.");
    }
}

fn onRemovableClick(self: *CoreApisDemo, _: Event.PointerEvent) void {
    self.removable_hits += 1;
    var buf: [64]u8 = undefined;
    const msg = std.fmt.bufPrint(&buf, "Removable clicks: {d}", .{
        self.removable_hits,
    }) catch return;
    dom.document().setElemText("core-listener-output", msg);
}

fn onWasmStreamClick(self: *CoreApisDemo, _: Event.PointerEvent) void {
    const resp_p = webapi.fetch("wasi_hello.wasm", null);
    defer resp_p.release();
    const compile_p = webapi.WebAssembly.compileStreaming(resp_p) catch {
        dom.document().setElemText(
            "core-output",
            "WebAssembly.compileStreaming unavailable.",
        );
        return;
    };
    defer compile_p.release();
    compile_p.thenFn(CoreApisDemo, self, onWasmCompiled, onWasmError);
}

fn onWasmCompiled(_: *CoreApisDemo, mod: webapi.WebAssembly.Module) void {
    _ = mod;
    dom.document().setElemText(
        "core-output",
        "WebAssembly.compileStreaming succeeded for wasi_hello.wasm!",
    );
}

fn onWasmError(_: *CoreApisDemo, _: zjb.Handle) void {
    dom.document().setElemText(
        "core-output",
        "WebAssembly.compileStreaming failed.",
    );
}
