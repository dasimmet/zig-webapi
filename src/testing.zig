//! Host-side unit tests for `webapi` modules and the in-memory `zjb` mock.

const std = @import("std");
const webapi = @import("webapi.zig");

const dom = webapi.dom;
const IDB = webapi.IndexedDb;
const zjb = webapi.zjb;
const Mock = zjb.Mock;

comptime {
    std.testing.refAllDecls(webapi);
}

/// Writes a single-file POSIX ustar tar archive into `buf` via
/// `std.tar.Writer` and returns the written slice.
fn buildSingleFileTar(
    buf: []u8,
    name: []const u8,
    payload: []const u8,
) ![]const u8 {
    std.debug.assert(name.len > 0);
    std.debug.assert(buf.len >= 2048);

    var out_w: std.Io.Writer = .fixed(buf);
    var tar_writer: std.tar.Writer = .{
        .underlying_writer = &out_w,
    };
    try tar_writer.writeFileBytes(name, payload, .{});
    try tar_writer.finishPedantically();
    return out_w.buffered();
}

test "zjb mock: handle lifecycle, double free detection, and leak tracking" {
    zjb.resetMock();
    try zjb.assertNoHandleLeaks();

    // 1. String allocation and release
    const s1 = zjb.string("hello");
    try std.testing.expectEqual(@as(u32, 1), zjb.unreleasedHandleCount());
    const s2 = zjb.string("world");
    try std.testing.expectEqual(@as(u32, 2), zjb.unreleasedHandleCount());

    s1.release();
    try std.testing.expectEqual(@as(u32, 1), zjb.unreleasedHandleCount());
    s2.release();
    try std.testing.expectEqual(@as(u32, 0), zjb.unreleasedHandleCount());
    try zjb.assertNoHandleLeaks();

    // 2. ConstHandles do not count toward leaks
    const cs = zjb.constString("constant");
    const g = zjb.global("document");
    _ = cs;
    _ = g;
    try std.testing.expectEqual(@as(u32, 0), zjb.unreleasedHandleCount());
    try zjb.assertNoHandleLeaks();

    // 3. Double free detection
    const s3 = zjb.string("double_free_test");
    try std.testing.expectEqual(@as(u32, 1), zjb.unreleasedHandleCount());
    s3.release();
    try std.testing.expectEqual(@as(u32, 0), zjb.unreleasedHandleCount());
    s3.release(); // second release
    try std.testing.expectError(
        error.JsHandleDoubleFree,
        zjb.assertNoHandleLeaks(),
    );

    // 4. Leak detection
    zjb.resetMock();
    const leaked = zjb.string("leaked_string");
    _ = leaked;
    try std.testing.expectError(
        error.LeakedJsHandles,
        zjb.assertNoHandleLeaks(),
    );

    zjb.resetMock();
    try zjb.assertNoHandleLeaks();
}

test "DOMRect fromHandle extracts fundamental fields and computes bounds" {
    const r = dom.DOMRect.fromHandle(.null);
    try std.testing.expectEqual(@as(f32, 0.0), r.x);
    try std.testing.expectEqual(@as(f32, 0.0), r.y);
    try std.testing.expectEqual(@as(f32, 0.0), r.width);
    try std.testing.expectEqual(@as(f32, 0.0), r.height);
    try std.testing.expectEqual(@as(f32, 0.0), r.top());
    try std.testing.expectEqual(@as(f32, 0.0), r.right());
    try std.testing.expectEqual(@as(f32, 0.0), r.bottom());
    try std.testing.expectEqual(@as(f32, 0.0), r.left());

    const rect: dom.DOMRect = .{
        .x = 10.0,
        .y = 20.0,
        .width = 100.0,
        .height = 50.0,
    };
    try std.testing.expectEqual(@as(f32, 20.0), rect.top());
    try std.testing.expectEqual(@as(f32, 110.0), rect.right());
    try std.testing.expectEqual(@as(f32, 70.0), rect.bottom());
    try std.testing.expectEqual(@as(f32, 10.0), rect.left());

    // Negative dimensions per W3C Geometry Interfaces
    const neg: dom.DOMRect = .{
        .x = 100.0,
        .y = 50.0,
        .width = -40.0,
        .height = -20.0,
    };
    try std.testing.expectEqual(@as(f32, 30.0), neg.top());
    try std.testing.expectEqual(@as(f32, 100.0), neg.right());
    try std.testing.expectEqual(@as(f32, 50.0), neg.bottom());
    try std.testing.expectEqual(@as(f32, 60.0), neg.left());
}

test "webapi.Fetch RequestInit" {
    const init = webapi.Fetch.RequestInit{
        .method = "POST",
        .body = "hello=world",
    };
    try std.testing.expectEqualStrings("POST", init.method);
    try std.testing.expectEqualStrings("hello=world", init.body.?);
}

test "webapi.IndexedDb TransactionMode @tagName" {
    try std.testing.expectEqualStrings(
        "readonly",
        @tagName(IDB.TransactionMode.readonly),
    );
    try std.testing.expectEqualStrings(
        "readwrite",
        @tagName(IDB.TransactionMode.readwrite),
    );
    try std.testing.expectEqualStrings(
        "versionchange",
        @tagName(IDB.TransactionMode.versionchange),
    );
}

test "webapi.Wasi WasiOptions and preopens" {
    const opts = webapi.Wasi.Options{
        .allocator = std.testing.allocator,
        .args = &.{ "zig", "build-exe", "main.zig" },
        .env = &.{
            .{ "ZIG_LIB_DIR", "/lib" },
            .{ "ZIG_GLOBAL_CACHE_DIR", "/cache/global" },
            .{ "ZIG_LOCAL_CACHE_DIR", "/cache/local" },
        },
        .preopens = &.{
            .{ .dir = "." },
            .{ .tar = .{ .path = "/lib" } },
            .{
                .indexed_fs = .{
                    .path = "/cache",
                    .db_name = "zig_cache",
                    .store_name = "cache",
                },
            },
        },
    };
    try std.testing.expectEqual(opts.args.len, 3);
    try std.testing.expectEqual(opts.env.len, 3);
    try std.testing.expectEqual(opts.preopens.len, 3);
    try std.testing.expectEqualStrings(".", opts.preopens[0].path());
    try std.testing.expectEqualStrings("/lib", opts.preopens[1].path());
    try std.testing.expectEqualStrings("/cache", opts.preopens[2].path());
}

test "webapi.Wasi virtual filesystem and in-memory tar mounting" {
    const allocator = std.testing.allocator;

    var tar_buf: [2048]u8 = undefined;
    const tar_bytes = try buildSingleFileTar(
        &tar_buf,
        "std/std.zig",
        "pub const ok = true;\n",
    );

    const wasi = try webapi.Wasi.init(.{
        .allocator = allocator,
        .args = &.{ "zig", "build-exe", "main.zig" },
        .preopens = &.{
            .{ .dir = "." },
            .{ .tar = .{ .path = "/lib", .bytes = tar_bytes } },
            .{ .dir = "/cache" },
        },
    });
    defer wasi.deinit();

    const fn_src = "export fn add(a: i32, b: i32) i32 { return a + b; }";
    try wasi.fs.writeFile("main.zig", fn_src);
    try std.testing.expect(wasi.fs.fileExists("main.zig"));
    try std.testing.expect(wasi.fs.fileExists("/main.zig"));

    const content = wasi.fs.readFile("main.zig");
    try std.testing.expect(content != null);
    try std.testing.expectEqualStrings(fn_src, content.?);

    try wasi.fs.writeFile("/cache/test.txt", "cache data");
    try std.testing.expect(wasi.fs.fileExists("/cache/test.txt"));
    try std.testing.expectEqualStrings(
        "cache data",
        wasi.fs.readFile("/cache/test.txt").?,
    );

    try std.testing.expect(wasi.fs.fileExists("/lib/std/std.zig"));
    try std.testing.expectEqualStrings(
        "pub const ok = true;\n",
        wasi.fs.readFile("/lib/std/std.zig").?,
    );
}

test "webapi.Wasi resetForNextRun preserves virtual filesystem" {
    const allocator = std.testing.allocator;

    const wasi = try webapi.Wasi.init(.{
        .allocator = allocator,
        .args = &.{ "app", "arg1" },
        .preopens = &.{
            .{ .dir = "." },
        },
    });
    defer wasi.deinit();

    try wasi.fs.writeFile("file.txt", "persisted data");
    try wasi.resetForNextRun(&.{ "app", "arg2" });

    try std.testing.expect(wasi.fs.fileExists("file.txt"));
    const content = wasi.fs.readFile("file.txt");
    try std.testing.expect(content != null);
    try std.testing.expectEqualStrings("persisted data", content.?);
    try std.testing.expectEqual(wasi.args.len, 2);
    try std.testing.expectEqualStrings("arg2", wasi.args[1]);
}

test "webapi.Wasi removeFile and removeDirTree" {
    const allocator = std.testing.allocator;

    const wasi = try webapi.Wasi.init(.{
        .allocator = allocator,
        .args = &.{"app"},
        .preopens = &.{
            .{ .dir = "." },
            .{ .dir = "/cache" },
            .{ .dir = "/lib" },
        },
    });
    defer wasi.deinit();

    try wasi.fs.writeFile("out.wasm", "wasm binary");
    try wasi.fs.writeFile("/cache/a.o", "cache obj a");
    try wasi.fs.writeFile("/cache/nested/b.o", "cache obj b");
    try wasi.fs.writeFile("/lib/std.zig", "std library");

    try std.testing.expect(wasi.fs.fileExists("out.wasm"));
    try std.testing.expect(wasi.fs.fileExists("/cache/a.o"));
    try std.testing.expect(wasi.fs.fileExists("/cache/nested/b.o"));
    try std.testing.expect(wasi.fs.fileExists("/lib/std.zig"));

    // removeFile removes specific file
    try std.testing.expect(wasi.fs.removeFile("out.wasm"));
    try std.testing.expect(!wasi.fs.fileExists("out.wasm"));
    try std.testing.expect(!wasi.fs.removeFile("out.wasm"));

    // removeDirTree removes directory contents recursively
    try std.testing.expect(wasi.fs.removeDirTree("/cache"));
    try std.testing.expect(!wasi.fs.fileExists("/cache/a.o"));
    try std.testing.expect(!wasi.fs.fileExists("/cache/nested/b.o"));
    try std.testing.expect(wasi.fs.fileExists("/lib/std.zig"));
}

test "webapi.WebAssembly Suspending and async compile/instantiate" {
    Mock.reset();

    {
        try std.testing.expect(webapi.WebAssembly.isJspiSupported());

        var null_susp = webapi.WebAssembly.Suspending.null;
        try std.testing.expect(null_susp.isNull());
        null_susp.release();
        try std.testing.expect(null_susp.isNull());

        const fn_h = Mock.allocHandle("mock_fn");
        defer fn_h.release();
        var susp = try webapi.WebAssembly.Suspending.init(fn_h);
        try std.testing.expect(!susp.isNull());
        susp.release();
        try std.testing.expect(susp.isNull());

        const prom_h = try webapi.WebAssembly.promising(fn_h);
        prom_h.release();

        const wasm_hdr = "\x00asm\x01\x00\x00\x00";
        const cp = try webapi.WebAssembly.compile(wasm_hdr);
        cp.release();

        const ip = try webapi.WebAssembly.instantiateAsync(wasm_hdr, null);
        ip.release();
    }

    try Mock.assertNoHandleLeaks();
}

test "webapi.IndexedDb null handles and FileEntryData" {
    Mock.reset();

    try std.testing.expect(IDB.Database.null.isNull());
    try std.testing.expect(IDB.Transaction.null.isNull());
    try std.testing.expect(IDB.ObjectStore.null.isNull());

    const data = try std.testing.allocator.dupe(u8, "payload");
    const entry: IDB.ObjectStore.FileEntryData = .{
        .data = data,
        .mtime = 123_456,
    };
    defer std.testing.allocator.free(entry.data);
    try std.testing.expectEqual(@as(u64, 123_456), entry.mtime);
    try std.testing.expectEqualStrings("payload", entry.data);

    try Mock.assertNoHandleLeaks();
}

test "webapi.Wasi IndexedFs mount point read restore and write flush" {
    const allocator = std.testing.allocator;
    Mock.reset();

    const wasi = try webapi.Wasi.init(.{
        .allocator = allocator,
        .args = &.{"zig"},
        .preopens = &.{
            .{ .dir = "." },
            .{
                .indexed_fs = .{
                    .path = "/cache",
                    .db_name = "zig_cache",
                    .store_name = "cache",
                },
            },
        },
    });
    defer {
        wasi.deinit();
        Mock.assertNoHandleLeaks() catch unreachable;
    }

    try std.testing.expect(wasi.fs.areAllIndexedFsMountsReady());
    const mount_point = wasi.fs.findIndexedFsMountPoint("/cache/o/abc").?;
    try std.testing.expect(wasi.fs.findIndexedFsMountPoint("/cache") != null);
    try std.testing.expect(
        wasi.fs.findIndexedFsMountPoint("/cache2/a") == null,
    );
    try std.testing.expect(
        wasi.fs.findIndexedFsMountPoint("/lib/std.zig") == null,
    );
    try std.testing.expectEqualStrings(
        "o/abc",
        webapi.Wasi.FileSystem.indexedFsStoreKey("/cache/o/abc", "/cache").?,
    );
    try std.testing.expectEqualStrings(
        "foo/bar",
        webapi.Wasi.FileSystem.indexedFsStoreKey("/foo/bar", "/").?,
    );
    try std.testing.expect(
        webapi.Wasi.FileSystem.indexedFsStoreKey("/cache", "/cache") == null,
    );

    try wasi.fs.putMockIndexedFsEntry("/cache/o/abc", "cached-obj", 42_000_000);
    try std.testing.expect(!wasi.fs.fileExists("/cache/o/abc"));
    try std.testing.expect(mount_point.mock_entries.contains("o/abc"));
    try std.testing.expect(!mount_point.mock_entries.contains("/cache/o/abc"));

    const restored = wasi.fs.checkIndexedFsForRead("/cache/o/abc");
    try std.testing.expect(restored != null);
    try std.testing.expectEqual(@as(u64, 42_000_000), restored.?.mtime);
    try std.testing.expectEqualStrings("cached-obj", restored.?.data);
    try std.testing.expect(wasi.fs.fileExists("/cache/o/abc"));

    // Read-only open must not persist changes back on close/reset
    try wasi.fs.writeFileWithMtime("/cache/o/abc", "tmp-mem", 50_000_000);
    const ro_path = try allocator.dupe(u8, "/cache/o/abc");
    try wasi.fs.fds.put(10, .{
        .path = ro_path,
        .is_dir = false,
        .is_write = false,
        .was_written = false,
    });
    try wasi.resetForNextRun(&.{"zig"});
    const still_old = wasi.fs.getMockIndexedFsEntry("/cache/o/abc").?;
    try std.testing.expectEqualStrings("cached-obj", still_old.data);
    try std.testing.expectEqual(@as(u64, 42_000_000), still_old.mtime);

    // Open for writing must save data & mtime back to IndexedFs mount store
    try wasi.fs.writeFileWithMtime("/cache/o/abc", "updated-obj", 99_000_000);
    const rw_path = try allocator.dupe(u8, "/cache/o/abc");
    try wasi.fs.fds.put(11, .{
        .path = rw_path,
        .is_dir = false,
        .is_write = true,
        .was_written = true,
    });
    try wasi.resetForNextRun(&.{"zig"});
    const saved = wasi.fs.getMockIndexedFsEntry("/cache/o/abc").?;
    try std.testing.expectEqualStrings("updated-obj", saved.data);
    try std.testing.expectEqual(@as(u64, 99_000_000), saved.mtime);

    wasi.fs.removeIndexedFsEntry("/cache/o/abc");
    try std.testing.expect(
        wasi.fs.getMockIndexedFsEntry("/cache/o/abc") == null,
    );

    try wasi.fs.putMockIndexedFsEntry("/cache/o/def", "other", 10);
    wasi.fs.clearIndexedFsMountPoint("/cache");
    try std.testing.expect(
        wasi.fs.getMockIndexedFsEntry("/cache/o/def") == null,
    );

    // Exercise start, startPromise, and resetForNextRun handle cleanup
    const mock_inst = Mock.allocHandle("mock_inst");
    wasi.setInstance(webapi.WebAssembly.Instance.fromHandle(mock_inst));
    const start_p = try wasi.startPromise();
    start_p.release();
    _ = wasi.start();
    try wasi.resetForNextRun(&.{"zig"});
    try std.testing.expect(wasi.start_run_fn.isNull());
    try std.testing.expect(wasi.start_exports_h.isNull());
    try std.testing.expect(wasi.start_resolve_h.isNull());
}

test "webapi.dom wrappers release handles without leaks" {
    Mock.reset();
    {
        const perf = dom.window().performance();
        defer perf.release();
        _ = perf.now();

        const nav = dom.window().navigator();
        defer nav.release();
        const cb = nav.clipboard();
        defer cb.release();
        const wp = cb.writeText("abc");
        wp.release();
        const rp = cb.readText();
        rp.release();

        const evt_h = Mock.allocHandle("mock_evt");
        defer evt_h.release();
        const ev = webapi.Event.fromHandle(evt_h);
        ev.preventDefault();
        ev.stopPropagation();
        ev.stopImmediatePropagation();
        _ = ev.defaultPrevented();
        _ = ev.bubbles();
        _ = ev.cancelable();
        _ = ev.isTrusted();
        _ = ev.timeStamp();
        var str_buf: [16]u8 = undefined;
        _ = ev.eventType(&str_buf);

        const kb = webapi.Event.KeyboardEvent.fromEvent(ev);
        kb.preventDefault();
        _ = kb.key(&str_buf);
        _ = kb.code(&str_buf);
        _ = kb.ctrlKey();
        _ = kb.shiftKey();
        _ = kb.altKey();
        _ = kb.metaKey();
        _ = kb.repeat();
        _ = kb.isComposing();

        const me = webapi.Event.MouseEvent.fromEvent(ev);
        _ = me.button();
        _ = me.buttons();
        _ = me.clientX();
        _ = me.clientY();
        _ = me.offsetX();
        _ = me.offsetY();

        const pe = webapi.Event.PointerEvent.fromMouseEvent(me);
        _ = pe.pointerId();
        _ = pe.pointerType(&str_buf);
        _ = pe.isPrimary();
        _ = pe.clientX();

        const we = webapi.Event.WheelEvent.fromEvent(ev);
        _ = we.deltaX();
        _ = we.deltaY();
        _ = we.deltaZ();
        _ = we.deltaMode();
        _ = we.shiftKey();

        const ce = webapi.Event.ClipboardEvent.fromEvent(ev);
        const dt = ce.clipboardData();
        defer dt.release();
        if (try dt.getDataAlloc(std.testing.allocator, "text")) |data| {
            std.testing.allocator.free(data);
        }

        const mqle = webapi.Event.MediaQueryListEvent.fromEvent(ev);
        _ = mqle.matches();
        _ = mqle.media(&str_buf);

        const ev_ns = webapi.Event;
        try std.testing.expect(
            ev_ns.EventFor("keydown") == ev_ns.KeyboardEvent,
        );
        try std.testing.expect(ev_ns.EventFor("paste") == ev_ns.ClipboardEvent);
        try std.testing.expect(ev_ns.EventFor("mousedown") == ev_ns.MouseEvent);
        try std.testing.expect(ev_ns.EventFor("mousemove") == ev_ns.MouseEvent);
        try std.testing.expect(ev_ns.EventFor("mouseup") == ev_ns.MouseEvent);
        try std.testing.expect(ev_ns.EventFor("click") == ev_ns.PointerEvent);
        try std.testing.expect(
            ev_ns.EventFor("contextmenu") == ev_ns.PointerEvent,
        );
        try std.testing.expect(ev_ns.EventFor("wheel") == ev_ns.WheelEvent);
        try std.testing.expect(
            ev_ns.EventFor("change") == ev_ns.MediaQueryListEvent,
        );

        const el_h = Mock.allocHandle("mock_el");
        const el = dom.Element.fromHandle(el_h);
        defer el.release();
        const st = el.style();
        defer st.release();
        st.setProperty("cursor", "text");

        const mql = dom.window().matchMedia("(prefers-color-scheme: dark)");
        defer mql.release();
        try std.testing.expect(!mql.isNull());
        _ = mql.matches();
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.Wasi.FileSystem standalone lifecycle" {
    const allocator = std.testing.allocator;
    const FS = webapi.Wasi.FileSystem;

    try std.testing.expectEqual(@as(i32, 0), FS.STDIN_FILENO);
    try std.testing.expectEqual(@as(i32, 1), FS.STDOUT_FILENO);
    try std.testing.expectEqual(@as(i32, 2), FS.STDERR_FILENO);
    try std.testing.expectEqual(@as(i32, 3), FS.FIRST_PREOPEN_FD);

    var empty_fs: FS = undefined;
    try empty_fs.init(.{ .allocator = allocator });
    defer empty_fs.deinit();
    try std.testing.expectEqual(@as(i32, 3), empty_fs.next_fd);

    var fs: FS = undefined;
    try fs.init(.{
        .allocator = allocator,
        .preopens = &.{
            .{ .dir = "." },
            .{ .dir = "/cache" },
        },
    });
    defer fs.deinit();
    try std.testing.expectEqual(@as(i32, 5), fs.next_fd);

    try std.testing.expect(fs.isPreopenOrRoot("/"));
    try std.testing.expect(fs.isPreopenOrRoot("/cache"));
    try std.testing.expect(!fs.isPreopenOrRoot("/tmp"));

    try fs.writeFile("/cache/item.bin", "hello");
    try std.testing.expect(fs.fileExists("/cache/item.bin"));
    try std.testing.expectEqualStrings(
        "hello",
        fs.readFile("/cache/item.bin").?,
    );

    const fd_path = try allocator.dupe(u8, "/cache/item.bin");
    try fs.fds.put(5, .{ .path = fd_path, .is_dir = false });
    fs.resetFds();
    try std.testing.expectEqual(@as(usize, 0), fs.fds.count());
    try std.testing.expectEqual(@as(i32, 5), fs.next_fd);

    try std.testing.expect(fs.removeDirTree("/cache"));
    try std.testing.expect(!fs.fileExists("/cache/item.bin"));
}

test "webapi.Promise.Typed wrappers and handle cleanup" {
    Mock.reset();
    {
        const Ctx = struct {
            void_calls: u32 = 0,
            code_val: i32 = 0,
            mod_calls: u32 = 0,

            fn onVoid(self: *@This()) void {
                self.void_calls += 1;
            }

            fn onCode(self: *@This(), code: i32) void {
                self.code_val = code;
            }

            fn onMod(self: *@This(), mod: webapi.WebAssembly.Module) void {
                if (!mod.isNull()) self.mod_calls += 1;
            }
        };

        var ctx: Ctx = .{};

        const nav = dom.window().navigator();
        defer nav.release();
        const cb = nav.clipboard();
        defer cb.release();
        const wp = cb.writeText("hi");
        try std.testing.expect(!wp.isNull());
        wp.thenFn(Ctx, &ctx, &Ctx.onVoid, null);
        wp.release();

        const p_code_h = Mock.allocHandle("mock_i32_promise");
        const p_code = webapi.Promise.Typed(i32).fromHandle(p_code_h);
        try std.testing.expect(!p_code.isNull());
        p_code.thenFn(Ctx, &ctx, &Ctx.onCode, null);
        p_code.release();

        const p_mod_h = Mock.allocHandle("mock_mod_promise");
        const p_mod = webapi.Promise.Typed(webapi.WebAssembly.Module)
            .fromHandle(p_mod_h);
        try std.testing.expect(!p_mod.isNull());
        p_mod.thenFn(Ctx, &ctx, &Ctx.onMod, null);
        p_mod.release();
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.Promise.Typed.thenFnOwned wrappers and handle cleanup" {
    Mock.reset();
    {
        const Ctx = struct {
            void_calls: u32 = 0,
            code_val: i32 = 0,
            mod_calls: u32 = 0,
            err_calls: u32 = 0,

            fn onVoid(self: *@This()) void {
                self.void_calls += 1;
            }

            fn onCode(self: *@This(), code: i32) void {
                self.code_val = code;
            }

            fn onMod(self: *@This(), mod: webapi.WebAssembly.Module) void {
                defer mod.release();
                if (!mod.isNull()) self.mod_calls += 1;
            }

            fn onErr(self: *@This(), err_h: zjb.Handle) void {
                defer if (!err_h.isNull()) err_h.release();
                self.err_calls += 1;
            }
        };

        var ctx: Ctx = .{};

        const p_void_h = Mock.allocHandle("mock_owned_void_promise");
        const p_void = webapi.Promise.Typed(void).fromHandle(p_void_h);
        try std.testing.expect(!p_void.isNull());
        p_void.thenFnOwned(Ctx, &ctx, &Ctx.onVoid, &Ctx.onErr);
        p_void.release();

        const p_code_h = Mock.allocHandle("mock_owned_i32_promise");
        const p_code = webapi.Promise.Typed(i32).fromHandle(p_code_h);
        try std.testing.expect(!p_code.isNull());
        p_code.thenFnOwned(Ctx, &ctx, &Ctx.onCode, &Ctx.onErr);
        p_code.release();

        const p_mod_h = Mock.allocHandle("mock_owned_mod_promise");
        const p_mod = webapi.Promise.Typed(webapi.WebAssembly.Module)
            .fromHandle(p_mod_h);
        try std.testing.expect(!p_mod.isNull());
        p_mod.thenFnOwned(Ctx, &ctx, &Ctx.onMod, &Ctx.onErr);
        p_mod.release();
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi shared callback dispatcher and trampolines" {
    Mock.reset();
    {
        const State = struct {
            count: u32 = 0,
            fn onCall(self: *@This(), h: zjb.Handle) void {
                _ = h;
                self.count += 1;
            }
            fn onOther(self: *@This(), h: zjb.Handle) void {
                _ = h;
                self.count += 2;
            }
        };
        const EmptyCtx = struct {
            fn onEmpty(_: *@This(), _: zjb.Handle) void {}
        };

        var state: State = .{};
        var state2: State = .{};
        var empty: EmptyCtx = .{};
        const target = Mock.allocHandle("mock_target");
        defer target.release();

        const callback = @import("callback.zig");
        const m1 = callback.memoizeCallback(State, false, &State.onCall);
        const m2 = callback.memoizeCallback(State, false, &State.onCall);
        const m_other = callback.memoizeCallback(State, false, &State.onOther);
        const m_owned = callback.memoizeCallback(State, true, &State.onCall);
        const m_empty = callback.memoizeCallback(
            EmptyCtx,
            false,
            &EmptyCtx.onEmpty,
        );
        try std.testing.expect(!m1.isNull());
        try std.testing.expectEqual(m1, m2);
        try std.testing.expect(m1 != m_other);
        try std.testing.expect(m1 != m_owned);
        try std.testing.expect(m1 != m_empty);
        try std.testing.expectEqual(@as(u32, 1), Mock.unreleased_count);

        const f1 = webapi.boundFunction(State, &state, &State.onCall);
        defer f1.release();
        const f1b = webapi.boundFunction(State, &state2, &State.onCall);
        defer f1b.release();
        try std.testing.expect(@backingInt(f1) != @backingInt(f1b));

        const f2 = webapi.boundFunctionOwned(State, &state, &State.onCall);
        defer f2.release();
        const f3 = webapi.boundFunction(EmptyCtx, &empty, &EmptyCtx.onEmpty);
        defer f3.release();

        webapi.boundEventListener(
            State,
            "click",
            target,
            &State.onCall,
            &state,
        );
        webapi.boundEventListenerOwned(
            EmptyCtx,
            "click",
            target,
            &EmptyCtx.onEmpty,
            &empty,
        );
    }
    try Mock.assertNoHandleLeaks();
}

test "dom.Window setTimeout and setInterval typed callbacks" {
    Mock.reset();
    {
        const TimerCtx = struct {
            ticks: u32 = 0,
            fn onTimeout(self: *@This()) void {
                self.ticks += 1;
            }
            fn onInterval(self: *@This()) void {
                self.ticks += 10;
            }
        };

        var ctx: TimerCtx = .{};
        const win = dom.window();
        const tid = win.setTimeout(TimerCtx, &ctx, TimerCtx.onTimeout, 25);
        win.clearTimeout(tid);
        const iid = win.setInterval(TimerCtx, &ctx, TimerCtx.onInterval, 50);
        win.clearInterval(iid);

        const opened = win.open("webapi/", "_blank");
        if (!opened.isNull()) opened.release();
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.dom typed event listeners via boundEventListenerTyped" {
    Mock.reset();
    {
        const ListenerCtx = struct {
            count: u32 = 0,

            fn onKey(self: *@This(), ev: webapi.Event.KeyboardEvent) void {
                if (!ev.isNull()) self.count += 1;
            }
            fn onClick(self: *@This(), ev: webapi.Event.PointerEvent) void {
                if (!ev.isNull()) self.count += 1;
            }
            fn onChange(
                self: *@This(),
                ev: webapi.Event.MediaQueryListEvent,
            ) void {
                if (!ev.isNull()) self.count += 1;
            }
            fn onGeneric(self: *@This(), ev: webapi.Event) void {
                if (!ev.isNull()) self.count += 1;
            }
        };

        var ctx: ListenerCtx = .{};
        const h = Mock.allocHandle("mock_target");
        defer h.release();

        const win = dom.window();
        win.addEventListener("keydown", ListenerCtx, &ctx, ListenerCtx.onKey);
        win.addEventListenerOwned(
            "keydown",
            ListenerCtx,
            &ctx,
            ListenerCtx.onKey,
        );

        const doc = dom.document();
        doc.addEventListener("click", ListenerCtx, &ctx, ListenerCtx.onClick);

        const el = dom.Element.fromHandle(h);
        el.addEventListener("click", ListenerCtx, &ctx, ListenerCtx.onClick);
        el.addEventListenerOwned(
            "click",
            ListenerCtx,
            &ctx,
            ListenerCtx.onClick,
        );

        const mql = dom.MediaQueryList.fromHandle(h);
        mql.addChangeListener(ListenerCtx, &ctx, ListenerCtx.onChange);
        mql.addEventListener(
            "change",
            ListenerCtx,
            &ctx,
            ListenerCtx.onChange,
        );

        const vv = dom.VisualViewport.fromHandle(h);
        vv.addEventListener(
            "resize",
            ListenerCtx,
            &ctx,
            ListenerCtx.onGeneric,
        );
        vv.addEventListenerOwned(
            "resize",
            ListenerCtx,
            &ctx,
            ListenerCtx.onGeneric,
        );

        const sw = dom.ServiceWorker.fromHandle(h);
        sw.addEventListener(
            "statechange",
            ListenerCtx,
            &ctx,
            ListenerCtx.onGeneric,
        );

        const swc = dom.ServiceWorkerContainer.fromHandle(h);
        swc.addEventListener(
            "controllerchange",
            ListenerCtx,
            &ctx,
            ListenerCtx.onGeneric,
        );

        const swr = dom.ServiceWorkerRegistration.fromHandle(h);
        swr.addEventListener(
            "updatefound",
            ListenerCtx,
            &ctx,
            ListenerCtx.onGeneric,
        );
    }
    try Mock.assertNoHandleLeaks();
}

test "Crypto: window.crypto, getRandomValues, randomUUID, and SubtleCrypto lifecycle" {
    // Warm up the singleton TextEncoder/TextDecoder cache before resetMock so
    // handle-leak assertions only measure handles allocated during the test.
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    zjb.resetMock();
    try zjb.assertNoHandleLeaks();
    {
        // Global & Window accessors
        const c_global = webapi.Crypto.global();
        try std.testing.expect(!c_global.isNull());

        try std.testing.expect(webapi.Crypto.isSupported());
        try std.testing.expect(webapi.Crypto.null.isNull());

        // getRandomValues (empty, small, and >65536 chunked)
        var empty: [0]u8 = .{};
        c_global.getRandomValues(&empty);

        var small: [32]u8 = undefined;
        c_global.getRandomValues(&small);

        var large: [70000]u8 = undefined;
        c_global.getRandomValues(&large);

        _ = c_global.random(u64);
        const rng = c_global.stdRandom();
        _ = rng.int(u32);

        // randomUUID (buffer & allocator)
        var uuid_buf: [64]u8 = undefined;
        const uuid_slice = c_global.randomUUID(&uuid_buf);
        _ = uuid_slice;

        const uuid_alloc = try c_global.randomUUIDAlloc(std.testing.allocator);
        defer std.testing.allocator.free(uuid_alloc);

        // SubtleCrypto, CryptoKey, CryptoKeyPair
        const subtle = c_global.subtle();
        defer subtle.release();
        try std.testing.expect(!subtle.isNull());

        const digest_p = subtle.digest(.@"SHA-256", "hello");
        digest_p.release();

        const alg = zjb.global("Object").new(.{});
        defer alg.release();

        const key = webapi.Crypto.CryptoKey.fromHandle(zjb.string("secret"));
        defer key.release();
        try std.testing.expectEqual(@as(?webapi.Crypto.KeyType, null), key.keyType());
        try std.testing.expectEqual(
            @as(?webapi.Crypto.KeyType, .secret),
            std.meta.stringToEnum(webapi.Crypto.KeyType, "secret"),
        );
        _ = key.extractable();
        const key_alg = key.algorithm();
        key_alg.release();
        const key_usages = key.usages();
        key_usages.release();

        const pair = webapi.Crypto.CryptoKeyPair.fromHandle(Mock.allocHandle("CryptoKeyPair"));
        defer pair.release();
        const pub_k = pair.publicKey();
        pub_k.release();
        const priv_k = pair.privateKey();
        priv_k.release();

        const enc_p = subtle.encrypt(alg, key, "plaintext");
        enc_p.release();
        const dec_p = subtle.decrypt(alg, key, "ciphertext");
        dec_p.release();
        const sign_p = subtle.sign(alg, key, "message");
        sign_p.release();
        const verify_p = subtle.verify(alg, key, "sig", "message");
        verify_p.release();
        const gen_p = subtle.generateKey(alg, true, &.{ .encrypt, .decrypt });
        gen_p.release();
        const derive_k_p = subtle.deriveKey(alg, key, alg, false, &.{.deriveKey});
        derive_k_p.promise.release();
        const derive_b_p = subtle.deriveBits(alg, key, 256);
        derive_b_p.release();
        const import_p = subtle.importRawKey(.raw, "raw-key-bytes", alg, true, &.{.encrypt});
        import_p.promise.release();
        const export_p = subtle.exportKey(.jwk, key);
        export_p.release();
        const wrap_p = subtle.wrapKey(.raw, key, key, alg);
        wrap_p.release();
        const unwrap_p = subtle.unwrapKey(.raw, "wrapped", key, alg, alg, true, &.{.decrypt});
        unwrap_p.promise.release();
    }
    try zjb.assertNoHandleLeaks();
}

test "webapi.WebRTC, WebSocket, and BroadcastChannel typed event wrappers" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const ev_ns = webapi.Event;
        try std.testing.expect(ev_ns.EventFor("message") == ev_ns.MessageEvent);
        try std.testing.expect(ev_ns.EventFor("messageerror") == ev_ns.MessageEvent);
        try std.testing.expect(ev_ns.EventFor("close") == ev_ns.CloseEvent);
        try std.testing.expect(
            ev_ns.EventFor("icecandidate") == ev_ns.RTCPeerConnectionIceEvent,
        );
        try std.testing.expect(
            ev_ns.EventFor("icecandidateerror") ==
                ev_ns.RTCPeerConnectionIceErrorEvent,
        );
        try std.testing.expect(
            ev_ns.EventFor("datachannel") == ev_ns.RTCDataChannelEvent,
        );
        try std.testing.expect(ev_ns.EventFor("open") == ev_ns);
        try std.testing.expect(ev_ns.EventFor("error") == ev_ns);

        const evt_h = Mock.allocHandle("mock_rtc_evt");
        defer evt_h.release();
        var buf: [32]u8 = undefined;

        const msg_ev = ev_ns.MessageEvent.fromHandle(evt_h);
        const data_h = msg_ev.data();
        data_h.release();
        _ = msg_ev.origin(&buf);
        _ = msg_ev.lastEventId(&buf);

        const close_ev = ev_ns.CloseEvent.fromHandle(evt_h);
        _ = close_ev.code();
        _ = close_ev.reason(&buf);
        _ = close_ev.wasClean();

        const dc_ev = ev_ns.RTCDataChannelEvent.fromHandle(evt_h);
        const ch = dc_ev.channel();
        ch.release();

        const ice_ev = ev_ns.RTCPeerConnectionIceEvent.fromHandle(evt_h);
        if (ice_ev.candidate()) |cand| {
            cand.release();
        }
        _ = ice_ev.url(&buf);

        const ice_err_ev = ev_ns.RTCPeerConnectionIceErrorEvent.fromHandle(evt_h);
        _ = ice_err_ev.address(&buf);
        _ = ice_err_ev.port();
        _ = ice_err_ev.url(&buf);
        _ = ice_err_ev.errorCode();
        _ = ice_err_ev.errorText(&buf);

        const ListenerCtx = struct {
            count: u32 = 0,

            fn onGeneric(self: *@This(), ev: ev_ns) void {
                if (!ev.isNull()) self.count += 1;
            }
            fn onMessage(self: *@This(), ev: ev_ns.MessageEvent) void {
                if (!ev.isNull()) self.count += 1;
            }
            fn onClose(self: *@This(), ev: ev_ns.CloseEvent) void {
                if (!ev.isNull()) self.count += 1;
            }
            fn onIce(self: *@This(), ev: ev_ns.RTCPeerConnectionIceEvent) void {
                if (!ev.isNull()) self.count += 1;
            }
            fn onIceErr(
                self: *@This(),
                ev: ev_ns.RTCPeerConnectionIceErrorEvent,
            ) void {
                if (!ev.isNull()) self.count += 1;
            }
            fn onDc(self: *@This(), ev: ev_ns.RTCDataChannelEvent) void {
                if (!ev.isNull()) self.count += 1;
            }
        };

        var ctx: ListenerCtx = .{};
        const target_h = Mock.allocHandle("mock_rtc_target");
        defer target_h.release();

        const pc = webapi.WebRTC.RTCPeerConnection.fromHandle(target_h);
        pc.addEventListener("icecandidate", ListenerCtx, &ctx, ListenerCtx.onIce);
        pc.addEventListener(
            "icecandidateerror",
            ListenerCtx,
            &ctx,
            ListenerCtx.onIceErr,
        );
        pc.addEventListener("datachannel", ListenerCtx, &ctx, ListenerCtx.onDc);
        pc.addEventListener(
            "connectionstatechange",
            ListenerCtx,
            &ctx,
            ListenerCtx.onGeneric,
        );
        pc.addEventListenerOwned(
            "icecandidate",
            ListenerCtx,
            &ctx,
            ListenerCtx.onIce,
        );

        const dc = webapi.WebRTC.RTCDataChannel.fromHandle(target_h);
        dc.addEventListener("open", ListenerCtx, &ctx, ListenerCtx.onGeneric);
        dc.addEventListener("message", ListenerCtx, &ctx, ListenerCtx.onMessage);
        dc.addEventListener("close", ListenerCtx, &ctx, ListenerCtx.onClose);
        dc.addEventListenerOwned(
            "message",
            ListenerCtx,
            &ctx,
            ListenerCtx.onMessage,
        );

        const ws = webapi.WebSocket.fromHandle(target_h);
        ws.addEventListener("open", ListenerCtx, &ctx, ListenerCtx.onGeneric);
        ws.addEventListener("message", ListenerCtx, &ctx, ListenerCtx.onMessage);
        ws.addEventListener("close", ListenerCtx, &ctx, ListenerCtx.onClose);
        ws.addEventListenerOwned("close", ListenerCtx, &ctx, ListenerCtx.onClose);

        const bc = webapi.BroadcastChannel.fromHandle(target_h);
        bc.addEventListener("message", ListenerCtx, &ctx, ListenerCtx.onMessage);
        bc.addEventListenerOwned(
            "message",
            ListenerCtx,
            &ctx,
            ListenerCtx.onMessage,
        );

        const SdpCtx = struct {
            sdp_calls: u32 = 0,
            void_calls: u32 = 0,
            err_calls: u32 = 0,

            fn onSdp(
                self: *@This(),
                desc: webapi.WebRTC.RTCSessionDescription,
            ) void {
                if (!desc.isNull()) self.sdp_calls += 1;
            }
            fn onApplied(self: *@This()) void {
                self.void_calls += 1;
            }
            fn onErr(self: *@This(), _: zjb.Handle) void {
                self.err_calls += 1;
            }
        };

        var sdp_ctx: SdpCtx = .{};
        const desc = webapi.WebRTC.RTCSessionDescription.create(
            "offer",
            "v=0",
        );
        defer desc.release();
        pc.createOffer(SdpCtx, &sdp_ctx, &SdpCtx.onSdp, &SdpCtx.onErr);
        pc.createAnswer(SdpCtx, &sdp_ctx, &SdpCtx.onSdp, null);
        pc.setLocalDescription(
            desc,
            SdpCtx,
            &sdp_ctx,
            &SdpCtx.onApplied,
            null,
        );
        pc.setRemoteDescription(desc, SdpCtx, &sdp_ctx, null, null);
    }
    try Mock.assertNoHandleLeaks();
}

test "dom.Window.launchQueue, LaunchQueue.setConsumer, and LaunchParams" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        try std.testing.expect(dom.LaunchQueue.null.isNull());
        try std.testing.expect(dom.LaunchParams.null.isNull());

        const LaunchCtx = struct {
            calls: u32 = 0,
            fn onLaunch(self: *@This(), params: dom.LaunchParams) void {
                if (!params.isNull()) self.calls += 1;
            }
        };

        var ctx: LaunchCtx = .{};
        if (dom.window().launchQueue()) |lq| {
            defer lq.release();
            try std.testing.expect(!lq.isNull());
            lq.setConsumer(LaunchCtx, &ctx, &LaunchCtx.onLaunch);
        }

        const params_h = Mock.allocHandle("mock_launch_params");
        const params = dom.LaunchParams.fromHandle(params_h);
        defer params.release();
        try std.testing.expect(!params.isNull());

        var url_buf: [64]u8 = undefined;
        _ = params.targetURL(&url_buf);

        if (try params.targetURLAlloc(std.testing.allocator)) |allocated| {
            std.testing.allocator.free(allocated);
        }

        const files_h = params.files();
        files_h.release();
    }
    try Mock.assertNoHandleLeaks();
}

test "dom.Navigator.getInstalledRelatedApps and RelatedApplication" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        try std.testing.expect(dom.RelatedApplication.null.isNull());

        const AppsCtx = struct {
            checked: bool = false,
            fn onApps(self: *@This(), apps: dom.RelatedApplication.List) void {
                if (!apps.isNull() and apps.len() == 0) {
                    self.checked = true;
                }
            }
        };

        var ctx: AppsCtx = .{};
        const nav = dom.window().navigator();
        defer nav.release();
        if (nav.getInstalledRelatedApps()) |p| {
            defer p.release();
            try std.testing.expect(!p.isNull());
            p.thenFn(AppsCtx, &ctx, &AppsCtx.onApps, null);
        }

        const list_h = Mock.allocHandle("mock_related_apps");
        var list = dom.RelatedApplication.List.fromHandle(list_h);
        defer list.release();
        try std.testing.expect(!list.isNull());
        try std.testing.expectEqual(@as(usize, 0), list.len());
        try std.testing.expect(list.get(0) == null);
        try std.testing.expect(list.next() == null);

        const app_h = Mock.allocHandle("mock_related_app");
        const app = dom.RelatedApplication.fromHandle(app_h);
        defer app.release();
        try std.testing.expect(!app.isNull());
        var buf: [64]u8 = undefined;
        _ = app.platform(&buf);
        _ = app.id(&buf);
        _ = app.url(&buf);
        _ = app.version(&buf);
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.Worker, SharedWorker, MessageChannel, and Worker global scopes" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const Worker = webapi.Worker;
        const SharedWorker = Worker.SharedWorker;
        const MessageChannel = Worker.MessageChannel;
        const MessagePort = Worker.MessagePort;
        const DedicatedScope = Worker.DedicatedWorkerGlobalScope;
        const SharedScope = Worker.SharedWorkerGlobalScope;

        try std.testing.expect(Worker.null.isNull());
        try std.testing.expect(SharedWorker.null.isNull());
        try std.testing.expect(MessageChannel.null.isNull());
        try std.testing.expect(MessagePort.null.isNull());
        try std.testing.expect(DedicatedScope.null.isNull());
        try std.testing.expect(SharedScope.null.isNull());
        try std.testing.expect(Worker.WorkerLocation.null.isNull());
        try std.testing.expect(Worker.WorkerNavigator.null.isNull());

        try std.testing.expect(Worker.isSupported());
        try std.testing.expect(SharedWorker.isSupported());
        try std.testing.expect(MessageChannel.isSupported());

        const Ctx = struct {
            messages: u32 = 0,
            errors: u32 = 0,
            connects: u32 = 0,

            fn onMessage(self: *@This(), ev: webapi.Event.MessageEvent) void {
                const d = ev.data();
                d.release();
                const s = ev.source();
                s.release();
                if (ev.portAt(0)) |p| p.release();
                self.messages += 1;
            }

            fn onError(self: *@This(), ev: webapi.Event.ErrorEvent) void {
                var buf: [64]u8 = undefined;
                _ = ev.message(&buf);
                _ = ev.filename(&buf);
                _ = ev.lineno();
                _ = ev.colno();
                const err_v = ev.errorValue();
                err_v.release();
                self.errors += 1;
            }

            fn onConnect(self: *@This(), ev: webapi.Event.MessageEvent) void {
                if (ev.portAt(0)) |p| {
                    defer p.release();
                    p.start();
                }
                self.connects += 1;
            }
        };
        var ctx: Ctx = .{};

        const w = Worker.init("worker.js", .{
            .type = .module,
            .credentials = .@"same-origin",
            .name = "calc",
        });
        defer w.release();
        try std.testing.expect(!w.isNull());
        w.addEventListener("message", Ctx, &ctx, &Ctx.onMessage);
        w.addEventListener("error", Ctx, &ctx, &Ctx.onError);
        w.postText("hello worker");
        w.postBytes(&.{ 1, 2, 3, 4 });
        w.terminate();

        const w_plain = Worker.init("classic.js", null);
        defer w_plain.release();
        try std.testing.expect(!w_plain.isNull());

        const sw = SharedWorker.init("shared.js", .{
            .type = .module,
            .name = "shared-bus",
        });
        defer sw.release();
        try std.testing.expect(!sw.isNull());
        sw.addEventListener("error", Ctx, &ctx, &Ctx.onError);
        const sw_port = sw.port();
        defer sw_port.release();
        sw_port.start();
        sw_port.addEventListener("message", Ctx, &ctx, &Ctx.onMessage);
        sw_port.postText("ping");
        sw_port.postBytes("raw");
        sw_port.close();

        const ch = MessageChannel.init();
        defer ch.release();
        const p1 = ch.port1();
        defer p1.release();
        const p2 = ch.port2();
        defer p2.release();
        p1.start();
        p2.start();
        p1.postText("via channel");
        p1.close();
        p2.close();

        const d_scope = DedicatedScope.global();
        try std.testing.expect(!d_scope.isNull());
        var buf: [64]u8 = undefined;
        _ = d_scope.name(&buf);
        const w_loc = d_scope.location();
        defer w_loc.release();
        _ = w_loc.getHref(&buf);
        _ = w_loc.getOrigin(&buf);
        _ = w_loc.getProtocol(&buf);
        _ = w_loc.getHost(&buf);
        _ = w_loc.getHostname(&buf);
        _ = w_loc.getPort(&buf);
        _ = w_loc.getPathname(&buf);
        _ = w_loc.getSearch(&buf);
        _ = w_loc.getHash(&buf);

        const w_nav = d_scope.navigator();
        defer w_nav.release();
        _ = w_nav.hardwareConcurrency();
        _ = w_nav.onLine();
        _ = w_nav.userAgent(&buf);
        _ = w_nav.language(&buf);
        _ = w_nav.platform(&buf);
        const storage_h = w_nav.storage();
        storage_h.release();
        const locks_h = w_nav.locks();
        locks_h.release();

        d_scope.addEventListener("message", Ctx, &ctx, &Ctx.onMessage);
        d_scope.postText("reply");
        d_scope.postBytes("bytes");
        d_scope.importScripts(&.{ "a.js", "b.js" });
        d_scope.close();

        const s_scope = SharedScope.global();
        try std.testing.expect(!s_scope.isNull());
        _ = s_scope.name(&buf);
        s_scope.addEventListener("connect", Ctx, &ctx, &Ctx.onConnect);
        s_scope.close();

        const err_h = Mock.allocHandle("mock_error_event");
        const err_ev = webapi.Event.ErrorEvent.fromHandle(err_h);
        defer err_ev.release();
        ctx.onError(err_ev);
        try std.testing.expectEqual(@as(u32, 1), ctx.errors);
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.Blob and webapi.URL wrappers release handles without leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const Blob = webapi.Blob;
        const URL = webapi.URL;

        try std.testing.expect(Blob.null.isNull());
        try std.testing.expect(URL.null.isNull());
        try std.testing.expect(URL.SearchParams.null.isNull());
        try std.testing.expect(Blob.isSupported());
        try std.testing.expect(URL.isSupported());

        const b1 = Blob.fromBytes("hello", .{
            .type = "text/plain",
            .endings = .transparent,
        });
        defer b1.release();
        try std.testing.expect(!b1.isNull());
        _ = b1.size();
        var buf: [64]u8 = undefined;
        _ = b1.mimeType(&buf);

        const b2 = Blob.fromText("world", null);
        defer b2.release();
        const b_slice = b2.slice(0, 3, "text/plain");
        defer b_slice.release();
        const b_slice2 = b2.slice(1, null, null);
        defer b_slice2.release();

        const p_text = b1.text();
        p_text.release();
        const p_ab = b1.arrayBuffer();
        p_ab.release();
        const p_bytes = b1.bytes();
        p_bytes.release();
        const stream_h = b1.stream();
        stream_h.release();

        const obj_url = URL.createObjectURL(b1);
        URL.revokeObjectURL(obj_url);
        obj_url.release();
        URL.revokeObjectURL("blob:https://example.com/123");

        const u = URL.init("/path?a=1#frag", "https://example.com");
        defer u.release();
        try std.testing.expect(!u.isNull());
        _ = URL.canParse("https://example.com", null);
        if (URL.parse("https://example.com/x", null)) |parsed| {
            parsed.release();
        }
        _ = u.getHref(&buf);
        u.setHref("https://example.com/y");
        _ = u.getOrigin(&buf);
        _ = u.getProtocol(&buf);
        u.setProtocol("https:");
        _ = u.getUsername(&buf);
        u.setUsername("user");
        _ = u.getPassword(&buf);
        u.setPassword("pass");
        _ = u.getHost(&buf);
        u.setHost("example.com");
        _ = u.getHostname(&buf);
        u.setHostname("example.com");
        _ = u.getPort(&buf);
        u.setPort("443");
        _ = u.getPathname(&buf);
        u.setPathname("/z");
        _ = u.getSearch(&buf);
        u.setSearch("?k=v");
        _ = u.getHash(&buf);
        u.setHash("#top");
        _ = u.toString(&buf);
        _ = u.toJSON(&buf);

        const sp = u.searchParams();
        defer sp.release();
        _ = sp.size();
        sp.append("x", "1");
        sp.set("y", "2");
        _ = sp.has("x");
        if (sp.get("x", &buf)) |_| {}
        sp.sort();
        sp.delete("x");
        _ = sp.toString(&buf);

        const sp2 = URL.SearchParams.init("a=1&b=2");
        defer sp2.release();

        const resp = webapi.Fetch.Response.fromHandle(
            Mock.allocHandle("mock_resp"),
        );
        defer resp.release();
        const blob_p = resp.blob();
        blob_p.release();
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.Wasi fdStatSetFlags updates open descriptor flags" {
    const allocator = std.testing.allocator;
    const wasi = try webapi.Wasi.init(.{
        .allocator = allocator,
        .args = &.{"wasm-opt"},
        .preopens = &.{.{ .dir = "." }},
    });
    defer wasi.deinit();

    try std.testing.expectEqual(@as(i32, 0), wasi.fdStatSetFlags(0, 1));
    try std.testing.expectEqual(@as(i32, 0), wasi.fdStatSetFlags(3, 1));
    try std.testing.expectEqual(@as(i32, 8), wasi.fdStatSetFlags(999, 1));

    const open_fd: i32 = 10;
    const path = try allocator.dupe(u8, "/out.wasm");
    try wasi.fs.fds.put(open_fd, .{
        .path = path,
        .is_dir = false,
        .flags = 0,
    });

    try std.testing.expectEqual(
        @as(i32, 0),
        wasi.fdStatSetFlags(open_fd, 0x0001),
    );
    try std.testing.expectEqual(
        @as(i32, 0x0001),
        wasi.fs.fds.get(open_fd).?.flags,
    );
}

test "webapi.WebAudio wrappers release handles without leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const WebAudio = webapi.WebAudio;
        const AudioContext = WebAudio.AudioContext;

        try std.testing.expect(AudioContext.null.isNull());
        try std.testing.expect(WebAudio.AudioDestinationNode.null.isNull());
        try std.testing.expect(WebAudio.AudioBuffer.null.isNull());
        try std.testing.expect(WebAudio.AudioBufferSourceNode.null.isNull());
        try std.testing.expect(AudioContext.isSupported());

        const ctx = AudioContext.init();
        defer ctx.release();
        try std.testing.expect(!ctx.isNull());
        _ = ctx.state();
        _ = ctx.sampleRate();

        const dest = ctx.destination();
        defer dest.release();
        try std.testing.expect(!dest.isNull());

        const Ctx = struct {
            ended: u32 = 0,
            fn onEnded(self: *@This(), ev: webapi.Event) void {
                _ = ev;
                self.ended += 1;
            }
        };
        var handler_ctx: Ctx = .{};

        const audio_buf = ctx.createBuffer(1, 256, 48000.0);
        defer audio_buf.release();
        _ = audio_buf.sampleRate();
        _ = audio_buf.duration();
        _ = audio_buf.numberOfChannels();
        const pcm: [256]f32 = @splat(0.25);
        audio_buf.copyToChannel(&pcm, 0, 0);

        const buf_src = ctx.createBufferSource();
        defer buf_src.release();
        buf_src.setBuffer(audio_buf);
        buf_src.connect(dest);
        buf_src.addEventListener("ended", Ctx, &handler_ctx, Ctx.onEnded);
        buf_src.start();

        const raw_ab = Mock.allocHandle("mock_array_buffer");
        defer raw_ab.release();
        const dec_p = ctx.decodeAudioData(raw_ab);
        dec_p.release();

        const res_p = ctx.@"resume"();
        res_p.release();
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.Image wrapper releases handles without leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const Image = webapi.Image;
        try std.testing.expect(Image.null.isNull());
        try std.testing.expect(Image.isSupported());

        const img = Image.init();
        defer img.release();
        try std.testing.expect(!img.isNull());

        img.setSrc("dice.svg");
        const url_h = Mock.allocHandle("mock_blob_url");
        defer url_h.release();
        img.setSrc(url_h);

        var buf: [64]u8 = undefined;
        _ = img.getSrc(&buf);
        img.setAlt("dice");
        _ = img.alt(&buf);
        img.setWidth(256);
        img.setHeight(256);
        _ = img.width();
        _ = img.height();
        _ = img.naturalWidth();
        _ = img.naturalHeight();
        _ = img.complete();
        img.setCrossOrigin(.anonymous);
        img.setCrossOrigin(null);
        img.setDecoding(.async);

        const Ctx = struct {
            loaded: u32 = 0,
            fn onLoad(self: *@This(), ev: webapi.Event) void {
                _ = ev;
                self.loaded += 1;
            }
        };
        var ctx: Ctx = .{};
        img.addEventListener("load", Ctx, &ctx, Ctx.onLoad);

        const dec_p = img.decode();
        dec_p.release();

        const sized = Image.initWithSize(64, 64);
        sized.release();
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.CanvasRenderingContext2D releases handles without leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const Canvas2D = webapi.CanvasRenderingContext2D;
        try std.testing.expect(Canvas2D.null.isNull());

        const canvas = webapi.dom.document().createElement("canvas");
        defer canvas.release();

        const ctx = try Canvas2D.fromCanvas(canvas);
        defer ctx.release();
        try std.testing.expect(!ctx.isNull());

        const img = webapi.Image.init();
        defer img.release();

        ctx.drawImage(img, 0.0, 0.0);
        ctx.drawImageScaled(img, 0.0, 0.0, 64.0, 64.0);
        ctx.drawImageRect(img, 0.0, 0.0, 32.0, 32.0, 0.0, 0.0, 64.0, 64.0);
        ctx.clearRect(0.0, 0.0, 64.0, 64.0);
        ctx.fillRect(4.0, 4.0, 56.0, 56.0);
        ctx.strokeRect(4.0, 4.0, 56.0, 56.0);
        ctx.save();
        ctx.setFillStyle("#ffffff");
        ctx.setStrokeStyle("#f7a41d");
        ctx.setLineWidth(2.0);
        ctx.setFont("bold 24px sans-serif");
        var font_buf: [64]u8 = undefined;
        _ = ctx.getFont(&font_buf);
        ctx.setTextAlign(.center);
        ctx.setTextBaseline(.middle);
        ctx.setDirection(.ltr);
        ctx.fillText("zig-webapi", 32.0, 32.0);
        ctx.fillTextMaxWidth("zig-webapi", 32.0, 32.0, 60.0);
        ctx.strokeText("zig-webapi", 32.0, 32.0);
        ctx.strokeTextMaxWidth("zig-webapi", 32.0, 32.0, 60.0);
        const metrics = ctx.measureText("zig-webapi");
        defer metrics.release();
        try std.testing.expect(!metrics.isNull());
        try std.testing.expect(Canvas2D.TextMetrics.null.isNull());
        _ = metrics.width();
        _ = metrics.actualBoundingBoxLeft();
        _ = metrics.actualBoundingBoxRight();
        _ = metrics.actualBoundingBoxAscent();
        _ = metrics.actualBoundingBoxDescent();
        ctx.restore();
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.dom.parseDomString returns a Document without handle leaks" {
    Mock.reset();
    {
        const doc: webapi.dom.Document =
            webapi.dom.parseDomString("<svg/>", "image/svg+xml");
        defer doc.release();
        try std.testing.expect(!doc.isNull());
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.dom.getComputedStyle releases handles without leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const doc = webapi.dom.document();
        const win = webapi.dom.window();
        const elem = doc.createElement("div");
        defer elem.release();

        const doc_style = doc.getComputedStyle(elem, null);
        defer doc_style.release();
        try std.testing.expect(!doc_style.isNull());

        const win_style = win.getComputedStyle(elem, "::before");
        defer win_style.release();
        try std.testing.expect(!win_style.isNull());

        var buf: [64]u8 = undefined;
        _ = doc_style.getPropertyValue("color", &buf);
        const owned = try win_style.getPropertyValueAlloc(
            std.testing.allocator,
            "display",
        );
        std.testing.allocator.free(owned);
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.Date lifecycle and methods without handle leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const Date = webapi.Date;
        try std.testing.expect(Date.null.isNull());
        try std.testing.expect(Date.isSupported());

        const d1 = Date.init();
        defer d1.release();
        try std.testing.expect(!d1.isNull());

        const d2 = Date.initFromTimestamp(1_700_000_000_000.0);
        defer d2.release();
        const d3 = Date.initFromString("2026-11-20T12:00:00Z");
        defer d3.release();
        const d4 = Date.initFromParts(.{ .year = 2026, .month_index = 10 });
        defer d4.release();

        _ = Date.now();
        _ = Date.parse("2026-11-20T12:00:00Z");
        _ = Date.utc(.{ .year = 2026, .month_index = 10, .day = 20 });

        d1.setTime(1_700_000_000_000.0);
        _ = d1.getTime();
        _ = d1.getTimezoneOffset();

        d1.setFullYear(2026);
        _ = d1.getFullYear();
        d1.setMonth(10);
        _ = d1.getMonth();
        d1.setDate(20);
        _ = d1.getDate();
        _ = d1.getDay();
        d1.setHours(15);
        _ = d1.getHours();
        d1.setMinutes(30);
        _ = d1.getMinutes();
        d1.setSeconds(45);
        _ = d1.getSeconds();
        d1.setMilliseconds(500);
        _ = d1.getMilliseconds();

        d1.setUTCFullYear(2026);
        _ = d1.getUTCFullYear();
        d1.setUTCMonth(10);
        _ = d1.getUTCMonth();
        d1.setUTCDate(20);
        _ = d1.getUTCDate();
        _ = d1.getUTCDay();
        d1.setUTCHours(14);
        _ = d1.getUTCHours();
        d1.setUTCMinutes(30);
        _ = d1.getUTCMinutes();
        d1.setUTCSeconds(45);
        _ = d1.getUTCSeconds();
        d1.setUTCMilliseconds(500);
        _ = d1.getUTCMilliseconds();

        var buf: [128]u8 = undefined;
        _ = d1.toISOString(&buf);
        _ = d1.toUTCString(&buf);
        _ = d1.toDateString(&buf);
        _ = d1.toTimeString(&buf);
        _ = d1.toString(&buf);
        _ = d1.toLocaleString(null, &buf);
        _ = d1.toLocaleDateString("en-US", &buf);
        _ = d1.toLocaleTimeString(null, &buf);
        _ = d1.toJSON(&buf);

        const iso = try d1.toISOStringAlloc(std.testing.allocator);
        std.testing.allocator.free(iso);
        const full = try d1.toStringAlloc(std.testing.allocator);
        std.testing.allocator.free(full);
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.WebDAV URL, paths, PROPFIND parsing, and Fetch dispatch" {
    const alloc = std.testing.allocator;
    const WebDAV = webapi.WebDAV;

    const dav_root = "https://dav.example.com/dav/";
    const item_url = try WebDAV.buildDavItemUrl(
        alloc,
        dav_root,
        "Sync/Noten/backup 1.html",
    );
    defer alloc.free(item_url);
    try std.testing.expectEqualStrings(
        "https://dav.example.com/dav/Sync/Noten/backup%201.html",
        item_url,
    );

    const norm_dir = try WebDAV.normalizeRelativePath(
        alloc,
        "/Sync/.././Noten/",
        true,
    );
    defer alloc.free(norm_dir);
    try std.testing.expectEqualStrings("Sync/Noten/", norm_dir);
    try std.testing.expectEqualStrings("Sync/", WebDAV.parentDirPath(norm_dir));
    try std.testing.expectEqualStrings(
        "backup.html",
        WebDAV.basenameOfPath("Sync/backup.html"),
    );

    const joined = try WebDAV.joinDirAndFile(
        alloc,
        "Sync/",
        "notes",
        ".html",
    );
    defer alloc.free(joined);
    try std.testing.expectEqualStrings("Sync/notes.html", joined);

    const parent_dir = try WebDAV.dirnameOfFilePath(alloc, joined);
    defer alloc.free(parent_dir);
    try std.testing.expectEqualStrings("Sync/", parent_dir);

    var dir_entry = (try WebDAV.buildValidatedDavEntry(
        alloc,
        "/dav/Sync/html/",
        "Sync/",
        true,
        null,
        .{ .dav_root = dav_root },
    )).?;
    defer dir_entry.deinit(alloc);
    try std.testing.expect(dir_entry.is_dir);
    try std.testing.expectEqualStrings("Sync/html/", dir_entry.rel_path);

    var generic_entry = (try WebDAV.buildValidatedDavEntry(
        alloc,
        "/custom/dav/docs/notes.txt",
        "docs/",
        false,
        42,
        .{ .dav_root = "https://dav.example.com/custom/dav/" },
    )).?;
    defer generic_entry.deinit(alloc);
    try std.testing.expect(!generic_entry.is_dir);
    try std.testing.expectEqualStrings("docs/notes.txt", generic_entry.rel_path);
    try std.testing.expect((try WebDAV.buildValidatedDavEntry(
        alloc,
        "/custom/dav/docs/notes.txt",
        "docs/",
        false,
        42,
        .{
            .dav_root = "https://dav.example.com/custom/dav/",
            .allowed_extensions = &.{".html"},
        },
    )) == null);

    var auth_buf: [std.http.Client.basic_authorization.max_value_len]u8 =
        undefined;
    const auth_hdr = std.http.Client.basic_authorization.value(.{
        .scheme = "https",
        .user = .{ .raw = "alice" },
        .password = .{ .raw = "secret" },
    }, &auth_buf);

    Mock.reset();
    {
        const dav = WebDAV.init(.{
            .dav_root = dav_root,
            .auth_header = auth_hdr,
            .user_agent = "zig-webapi-test/1.0",
        });

        const sample_xml =
            \\<?xml version="1.0"?>
            \\<d:multistatus xmlns:d="DAV:">
            \\  <d:response>
            \\    <d:href>/dav/Sync/</d:href>
            \\  </d:response>
            \\</d:multistatus>
        ;
        const parsed_entries = try WebDAV.parsePropfindXml(
            alloc,
            sample_xml,
            "Sync/",
            .{ .dav_root = dav_root },
        );
        defer {
            for (parsed_entries) |*e| e.deinit(alloc);
            alloc.free(parsed_entries);
        }

        var cors_buf: [512]u8 = undefined;
        const cors_msg = WebDAV.formatCorsError(
            &cors_buf,
            "listing",
            "PROPFIND",
            dav_root,
            null,
        );
        try std.testing.expect(cors_msg.len > 0);

        const Cb = struct {
            fn done(_: *@This(), _: WebDAV.Response) void {}
        };
        var cb: Cb = .{};
        // Promise.thenFn does not settle in mock; use arena for in-flight ctx
        var req_arena = std.heap.ArenaAllocator.init(alloc);
        defer req_arena.deinit();
        const ralloc = req_arena.allocator();
        try dav.propfind(ralloc, "", .@"1", Cb, &cb, Cb.done);
        try dav.getFile(ralloc, "Sync/backup.html", Cb, &cb, Cb.done);
        try dav.putFile(
            ralloc,
            "Sync/backup.html",
            "text/html",
            "<html/>",
            Cb,
            &cb,
            Cb.done,
        );
        try dav.mkcol(ralloc, "Sync/NewDir/", Cb, &cb, Cb.done);
        try dav.deleteItem(ralloc, "Sync/old.html", Cb, &cb, Cb.done);
    }
    // Reset mock handles left unreleased by unsettled mock Promises
    Mock.reset();
    try Mock.assertNoHandleLeaks();
}

test "dom.Geolocation lifecycle, options, coordinates, and watch without handle leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const Geo = dom.Geolocation;
        try std.testing.expect(Geo.null.isNull());
        _ = Geo.isSupported();

        const geo = Geo.fromNavigator();
        defer geo.release();
        try std.testing.expect(!geo.isNull());

        const nav = dom.window().navigator();
        defer nav.release();
        const nav_geo = nav.geolocation();
        defer nav_geo.release();
        try std.testing.expect(!nav_geo.isNull());

        const opts: Geo.Options = .{
            .enable_high_accuracy = true,
            .timeout = 5000,
            .maximum_age = 1000,
        };
        const opts_h = opts.toHandle();
        opts_h.release();

        const pos = Geo.Position.fromHandle(Mock.allocHandle("GeolocationPosition"));
        defer pos.release();
        const coords = pos.coords();
        _ = coords.latitude;
        _ = coords.longitude;
        _ = coords.altitude;
        _ = coords.accuracy;
        _ = coords.altitude_accuracy;
        _ = coords.heading;
        _ = coords.speed;
        _ = pos.timestamp();

        try std.testing.expectEqual(@as(f64, 0.0), Geo.Coordinates.fromHandle(.null).latitude);

        const pos_err = Geo.PositionError.fromHandle(Mock.allocHandle("GeolocationPositionError"));
        defer pos_err.release();
        _ = pos_err.code();
        var msg_buf: [64]u8 = undefined;
        _ = pos_err.message(&msg_buf);

        const Ctx = struct {
            ok_count: usize = 0,
            err_count: usize = 0,
            fn onOk(c: *@This(), _: Geo.Position) void {
                c.ok_count += 1;
            }
            fn onErr(c: *@This(), _: Geo.PositionError) void {
                c.err_count += 1;
            }
        };
        var ctx: Ctx = .{};

        geo.getCurrentPosition(Ctx, &ctx, Ctx.onOk, Ctx.onErr, opts);
        geo.getCurrentPosition(Ctx, &ctx, Ctx.onOk, null, null);
        const wid = geo.watchPosition(Ctx, &ctx, Ctx.onOk, Ctx.onErr, opts);
        geo.clearWatch(wid);
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.File and dom.Share Data, Navigator.canShare, and Navigator.share without handle leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const File = webapi.File;
        const Share = dom.Share;
        try std.testing.expect(File.null.isNull());
        _ = File.isSupported();

        const f_bytes = File.fromBytes("abc", "bytes.bin", .{
            .type = "application/octet-stream",
            .last_modified = 1_700_000_000_000,
        });
        defer f_bytes.release();
        const f_text = File.fromText("hello share", "hello.txt", .{
            .type = "text/plain",
            .endings = .native,
        });
        defer f_text.release();
        const blob = webapi.Blob.fromText("blob body", .{ .type = "text/plain" });
        defer blob.release();
        const f_blob = File.fromBlob(blob, "blob.txt", null);
        defer f_blob.release();

        var buf: [64]u8 = undefined;
        _ = f_text.name(&buf);
        _ = f_text.webkitRelativePath(&buf);
        _ = f_text.size();
        _ = f_text.mimeType(&buf);
        _ = f_text.lastModified();
        const sliced = f_text.slice(0, 5, "text/plain");
        sliced.release();
        const text_p = f_text.text();
        text_p.release();
        const ab_p = f_text.arrayBuffer();
        ab_p.release();
        const bytes_p = f_text.bytes();
        bytes_p.release();
        const stream_h = f_text.stream();
        stream_h.release();

        const empty_data: Share.Data = .{};
        try std.testing.expect(empty_data.isEmpty());

        const data: Share.Data = .{
            .title = "zig-webapi",
            .text = "Share test",
            .url = "https://example.com",
            .files = &.{ f_text, f_bytes },
        };
        try std.testing.expect(!data.isEmpty());
        const data_h = data.toHandle();
        data_h.release();

        _ = Share.isSupported();
        _ = Share.isCanShareSupported();
        _ = Share.canShare(data);
        if (Share.share(data)) |p| {
            p.release();
        }

        const nav = dom.window().navigator();
        defer nav.release();
        _ = nav.isShareSupported();
        _ = nav.isCanShareSupported();
        _ = nav.canShare(data);
        if (nav.share(data)) |p| {
            p.release();
        }
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.File.List, dom.DataTransfer, DragEvent, and Element.files integration without handle leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const File = webapi.File;
        const DataTransfer = dom.DataTransfer;
        const DragEvent = webapi.Event.EventFor("drop");

        try std.testing.expect(DataTransfer.null.isNull());
        try std.testing.expect(File.List.null.isNull());
        var null_file_it = File.List.null.iterate();
        try std.testing.expect(null_file_it.next() == null);
        try std.testing.expect(DataTransfer.Item.null.isNull());
        try std.testing.expect(DataTransfer.ItemList.null.isNull());
        _ = DataTransfer.isSupported();

        const dt = DataTransfer.init();
        defer dt.release();
        try std.testing.expect(!dt.isNull());

        const f = File.fromText("dropped content", "drop.txt", .{ .type = "text/plain" });
        defer f.release();

        if (dt.addFile(f)) |item| {
            defer item.release();
            _ = item.kind();
            var mime_buf: [64]u8 = undefined;
            _ = item.mimeType(&mime_buf);
            if (item.getAsFile()) |as_file| {
                as_file.release();
            }
            const Ctx = struct {
                fn onStr(_: *@This(), _: zjb.Handle) void {}
            };
            var ctx: Ctx = .{};
            item.getAsString(Ctx, &ctx, Ctx.onStr);
        }

        const item_list = dt.items();
        defer item_list.release();
        if (item_list.addText("hello", "text/plain")) |txt_item| {
            txt_item.release();
        }
        var it_items = item_list;
        while (it_items.next()) |it| {
            it.release();
        }
        item_list.remove(0);
        item_list.clear();

        const file_list = dt.files();
        defer file_list.release();
        _ = file_list.len();
        if (file_list.get(0)) |first_file| {
            first_file.release();
        }
        var file_it = file_list.iterate();
        while (file_it.next()) |next_file| {
            next_file.release();
        }

        dt.setDropEffect(.copy);
        _ = dt.dropEffect();
        dt.setEffectAllowed(.copyMove);
        _ = dt.effectAllowed();
        dt.setData("text/plain", "drag payload");
        if (try dt.getDataAlloc(std.testing.allocator, "text/plain")) |txt| {
            std.testing.allocator.free(txt);
        }
        dt.clearData("text/plain");
        dt.clearData(null);
        const types_h = dt.types();
        types_h.release();

        const input_el = dom.document().createElement("input");
        defer input_el.release();
        input_el.setFiles(file_list);
        const el_files = input_el.files();
        el_files.release();

        const drag_ev = DragEvent.fromHandle(Mock.allocHandle("DragEvent"));
        defer drag_ev.release();
        const ev_dt = drag_ev.dataTransfer();
        ev_dt.release();
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.MediaStream, MediaDevices, MediaStreamTrack, MediaDeviceInfo, and MediaStreamTrackEvent without handle leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const MediaStream = webapi.MediaStream;
        const MediaDevices = webapi.MediaDevices;
        const MediaStreamTrack = webapi.MediaStreamTrack;
        const MediaDeviceInfo = webapi.MediaDeviceInfo;
        const TrackEvent = webapi.Event.EventFor("addtrack");

        try std.testing.expect(TrackEvent == webapi.Event.MediaStreamTrackEvent);
        try std.testing.expect(
            webapi.Event.EventFor("removetrack") == webapi.Event.MediaStreamTrackEvent,
        );
        try std.testing.expect(MediaStream.null.isNull());
        try std.testing.expect(MediaDevices.null.isNull());
        try std.testing.expect(MediaStreamTrack.null.isNull());
        try std.testing.expect(MediaStreamTrack.List.null.isNull());
        try std.testing.expect(MediaDeviceInfo.null.isNull());
        try std.testing.expect(MediaDeviceInfo.List.null.isNull());
        try std.testing.expect(TrackEvent.null.isNull());

        try std.testing.expectEqual(MediaStreamTrack.Kind.audio, MediaStreamTrack.Kind.fromString("audio"));
        try std.testing.expectEqual(MediaStreamTrack.Kind.video, MediaStreamTrack.Kind.fromString("video"));
        try std.testing.expectEqual(MediaStreamTrack.Kind.unknown, MediaStreamTrack.Kind.fromString("other"));
        try std.testing.expectEqual(MediaStreamTrack.ReadyState.live, MediaStreamTrack.ReadyState.fromString("live"));
        try std.testing.expectEqual(MediaStreamTrack.ReadyState.ended, MediaStreamTrack.ReadyState.fromString("ended"));
        try std.testing.expectEqual(MediaDeviceInfo.Kind.audioinput, MediaDeviceInfo.Kind.fromString("audioinput"));
        try std.testing.expectEqual(MediaDeviceInfo.Kind.audiooutput, MediaDeviceInfo.Kind.fromString("audiooutput"));
        try std.testing.expectEqual(MediaDeviceInfo.Kind.videoinput, MediaDeviceInfo.Kind.fromString("videoinput"));

        _ = MediaStream.isSupported();
        _ = MediaDevices.isSupported();
        _ = MediaDevices.isGetUserMediaSupported();
        _ = MediaDevices.isGetDisplayMediaSupported();

        const nav = dom.window().navigator();
        defer nav.release();
        const nav_md = nav.mediaDevices();
        defer nav_md.release();

        const md = MediaDevices.fromNavigator();
        defer md.release();

        const constraints: MediaDevices.Constraints = .{
            .audio = .{
                .constraints = .{
                    .device_id = "mic-0",
                    .echo_cancellation = true,
                    .noise_suppression = true,
                    .auto_gain_control = false,
                    .sample_rate = 48_000,
                    .channel_count = 1,
                },
            },
            .video = .{
                .constraints = .{
                    .device_id = "cam-0",
                    .width = 1280,
                    .height = 720,
                    .frame_rate = 30.0,
                    .facing_mode = .user,
                },
            },
        };
        const c_h = constraints.toHandle();
        c_h.release();

        const simple_c: MediaDevices.Constraints = .{
            .audio = .enabled,
            .video = .disabled,
        };
        if (md.getUserMedia(simple_c)) |p| p.release();
        if (md.getUserMedia(constraints)) |p| p.release();
        if (md.getDisplayMedia(null)) |p| p.release();
        if (md.getDisplayMedia(.{ .audio = true, .video = true })) |p| p.release();
        if (md.enumerateDevices()) |p| p.release();

        const stream = MediaStream.init();
        defer stream.release();
        var buf: [64]u8 = undefined;
        _ = stream.id(&buf);
        _ = stream.active();

        const track_a = MediaStreamTrack.fromHandle(Mock.allocHandle("MediaStreamTrack:audio"));
        defer track_a.release();
        _ = track_a.id(&buf);
        _ = track_a.label(&buf);
        _ = track_a.kind();
        _ = track_a.readyState();
        _ = track_a.enabled();
        track_a.setEnabled(false);
        _ = track_a.muted();
        _ = track_a.getSettings();
        const cloned_track = track_a.clone();
        cloned_track.stop();
        cloned_track.release();

        const from_tracks = MediaStream.fromTracks(&.{track_a});
        defer from_tracks.release();
        from_tracks.addTrack(track_a);
        from_tracks.removeTrack(track_a);
        const cloned_stream = from_tracks.clone();
        cloned_stream.stopAllTracks();
        cloned_stream.release();

        var all_tracks = stream.getTracks();
        all_tracks.release();
        var audio_tracks = stream.getAudioTracks();
        audio_tracks.release();
        var video_tracks = stream.getVideoTracks();
        video_tracks.release();

        // Verify non-empty list iteration for MediaStreamTrack.List and MediaDeviceInfo.List
        var mock_track_list = MediaStreamTrack.List.fromHandle(Mock.allocString("ab"));
        defer mock_track_list.release();
        try std.testing.expectEqual(@as(usize, 2), mock_track_list.len());
        while (mock_track_list.next()) |item| {
            item.stop();
            item.release();
        }
        try std.testing.expect(mock_track_list.get(99) == null);

        var mock_dev_list = MediaDeviceInfo.List.fromHandle(Mock.allocString("xy"));
        defer mock_dev_list.release();
        try std.testing.expectEqual(@as(usize, 2), mock_dev_list.len());
        while (mock_dev_list.next()) |dev| {
            _ = dev.deviceId(&buf);
            _ = dev.groupId(&buf);
            _ = dev.label(&buf);
            _ = dev.kind();
            dev.release();
        }

        const track_ev = TrackEvent.fromHandle(Mock.allocHandle("MediaStreamTrackEvent"));
        defer track_ev.release();
        const ev_track = track_ev.track();
        ev_track.release();
    }
    try Mock.assertNoHandleLeaks();
}

test "WebAudio MediaStreamAudioSourceNode, AnalyserNode, dom.HTMLMediaElement, and dom.HTMLVideoElement without handle leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const WebAudio = webapi.WebAudio;
        const ctx = WebAudio.AudioContext.init();
        defer ctx.release();

        const stream = webapi.MediaStream.init();
        defer stream.release();

        const src_node = ctx.createMediaStreamSource(stream);
        defer src_node.release();
        try std.testing.expect(!src_node.isNull());
        const node_stream = src_node.mediaStream();
        node_stream.release();

        const analyser = ctx.createAnalyser();
        defer analyser.release();
        try std.testing.expect(!analyser.isNull());

        analyser.setFftSize(512);
        _ = analyser.fftSize();
        _ = analyser.frequencyBinCount();
        _ = analyser.minDecibels();
        _ = analyser.maxDecibels();
        analyser.setSmoothingTimeConstant(0.8);
        _ = analyser.smoothingTimeConstant();

        var byte_wave: [64]u8 = @splat(128);
        var byte_freq: [32]u8 = @splat(0);
        var float_wave: [64]f32 = @splat(0.0);
        var float_freq: [32]f32 = @splat(-100.0);
        analyser.getByteTimeDomainData(&byte_wave);
        analyser.getByteFrequencyData(&byte_freq);
        analyser.getFloatTimeDomainData(&float_wave);
        analyser.getFloatFrequencyData(&float_freq);

        src_node.connect(analyser);
        const dest = ctx.destination();
        defer dest.release();
        analyser.connect(dest);
        analyser.disconnect();
        src_node.disconnect();

        const sus_p = ctx.@"suspend"();
        sus_p.release();
        const close_p = ctx.close();
        close_p.release();

        const video_el = dom.document().createElement("video");
        defer video_el.release();
        const video = video_el.asVideo();
        const media = video_el.asMedia();

        video.setPlaysInline(true);
        _ = video.playsInline();
        video.setWidth(640);
        video.setHeight(360);
        _ = video.width();
        _ = video.height();
        _ = video.videoWidth();
        _ = video.videoHeight();

        video.setMuted(true);
        video.setAutoplay(true);
        media.setControls(false);
        media.setLoop(false);
        media.setVolume(0.75);
        media.setCurrentTime(0.0);
        _ = media.muted();
        _ = media.autoplay();
        _ = media.controls();
        _ = media.loop();
        _ = media.paused();
        _ = media.ended();
        _ = media.volume();
        _ = media.currentTime();
        _ = media.duration();
        _ = media.readyState();

        video.setSrcObject(stream);
        if (video.srcObject()) |so| so.release();
        video.setSrcObject(null);

        media.setSrc("sample.webm");
        var src_buf: [64]u8 = undefined;
        _ = media.getSrc(&src_buf);

        const play_p = video.play();
        play_p.release();
        video.pause();
        media.load();

        const canvas_el = dom.document().createElement("canvas");
        defer canvas_el.release();
        const c2d = try webapi.CanvasRenderingContext2D.fromCanvas(canvas_el);
        defer c2d.release();
        c2d.drawImageScaled(video, 0.0, 0.0, 320.0, 180.0);
        c2d.beginPath();
        c2d.moveTo(0.0, 90.0);
        c2d.lineTo(320.0, 90.0);
        c2d.closePath();
        c2d.stroke();
        c2d.fill();
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.WebSocket, Event.MessageEvent payload helpers, and Event.CloseEvent without handle leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const WebSocket = webapi.WebSocket;
        const alloc = std.testing.allocator;

        try std.testing.expect(WebSocket.null.isNull());
        _ = WebSocket.isSupported();

        const ws = WebSocket.init("wss://ntfy.sh/zig-webapi-demo/ws");
        defer ws.release();
        try std.testing.expect(!ws.isNull());

        const ws_proto = WebSocket.initWithProtocol("wss://example.com/ws", "chat");
        ws_proto.release();

        const ws_protos = WebSocket.initWithProtocols("wss://example.com/ws", &.{ "v2.chat", "v1.chat" });
        ws_protos.release();

        _ = ws.readyState();
        _ = ws.isOpen();
        _ = ws.bufferedAmount();

        ws.setBinaryType(.arraybuffer);
        _ = ws.binaryType();

        var buf: [128]u8 = undefined;
        _ = ws.url(&buf);
        const u_alloc = try ws.urlAlloc(alloc);
        if (u_alloc.len > 0) alloc.free(u_alloc);

        _ = ws.protocol(&buf);
        const p_alloc = try ws.protocolAlloc(alloc);
        if (p_alloc.len > 0) alloc.free(p_alloc);

        _ = ws.extensions(&buf);
        const e_alloc = try ws.extensionsAlloc(alloc);
        if (e_alloc.len > 0) alloc.free(e_alloc);

        ws.send("raw-bytes");
        ws.sendBytes("binary-frame");
        ws.sendText("{\"event\":\"message\"}");

        const blob = webapi.Blob.fromText("blob-frame", .{ .type = "text/plain" });
        defer blob.release();
        ws.sendBlob(blob);

        const ab = webapi.createStandaloneUint8Array("abc");
        defer ab.release();
        ws.sendArrayBuffer(ab);

        const Ctx = struct {
            fn onOpen(_: *@This(), _: webapi.Event) void {}
            fn onMsg(_: *@This(), _: webapi.Event.MessageEvent) void {}
            fn onClose(_: *@This(), _: webapi.Event.CloseEvent) void {}
            fn onErr(_: *@This(), _: webapi.Event) void {}
        };
        var ctx: Ctx = .{};
        ws.addEventListener("open", Ctx, &ctx, Ctx.onOpen);
        ws.addEventListener("message", Ctx, &ctx, Ctx.onMsg);
        ws.addEventListener("close", Ctx, &ctx, Ctx.onClose);
        ws.addEventListener("error", Ctx, &ctx, Ctx.onErr);

        ws.close();
        ws.closeWithCode(.normal_closure, "bye");
        ws.closeWithCode(.going_away, null);

        const msg_ev = webapi.Event.MessageEvent.fromHandle(Mock.allocHandle("MessageEvent"));
        defer msg_ev.release();
        _ = msg_ev.dataKind();
        _ = msg_ev.dataString(&buf);
        const ds = try msg_ev.dataStringAlloc(alloc);
        if (ds.len > 0) alloc.free(ds);
        _ = try msg_ev.dataBytes(&buf);
        const db = try msg_ev.dataBytesAlloc(alloc);
        alloc.free(db);
        const dblob = msg_ev.dataBlob();
        dblob.release();

        const close_ev = webapi.Event.CloseEvent.fromHandle(Mock.allocHandle("CloseEvent"));
        defer close_ev.release();
        _ = close_ev.code();
        _ = close_ev.closeCode();
        _ = close_ev.wasClean();
        _ = close_ev.reason(&buf);
        const r_alloc = try close_ev.reasonAlloc(alloc);
        if (r_alloc.len > 0) alloc.free(r_alloc);
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.WebSocket, Event.MessageEvent, and Event.CloseEvent without handle leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const WebSocket = webapi.WebSocket;
        const Event = webapi.Event;
        const alloc = std.testing.allocator;

        try std.testing.expect(WebSocket.null.isNull());
        _ = WebSocket.isSupported();

        const ws = WebSocket.init("wss://ntfy.sh/zig-webapi-demo/ws");
        defer ws.release();
        try std.testing.expect(!ws.isNull());

        const ws_proto = WebSocket.initWithProtocol("wss://example.com/ws", "chat");
        ws_proto.release();

        const ws_protos = WebSocket.initWithProtocols("wss://example.com/ws", &.{ "v2.chat", "v1.chat" });
        ws_protos.release();

        const ws_opts = WebSocket.initWithOptions("wss://ntfy.sh/zig-webapi-demo/ws", .{
            .protocols = &.{ "v1", "json" },
            .binary_type = .arraybuffer,
        });
        ws_opts.release();

        _ = ws.readyState();
        _ = ws.isOpen();
        _ = ws.bufferedAmount();

        ws.setBinaryType(.arraybuffer);
        _ = ws.binaryType();

        var buf: [128]u8 = undefined;
        _ = ws.url(&buf);
        const u_alloc = try ws.urlAlloc(alloc);
        if (u_alloc.len > 0) alloc.free(u_alloc);

        _ = ws.protocol(&buf);
        const p_alloc = try ws.protocolAlloc(alloc);
        if (p_alloc.len > 0) alloc.free(p_alloc);

        _ = ws.extensions(&buf);
        const e_alloc = try ws.extensionsAlloc(alloc);
        if (e_alloc.len > 0) alloc.free(e_alloc);

        ws.send("raw-bytes");
        ws.sendBytes("binary-frame");
        ws.sendText("{\"event\":\"message\"}");

        const blob = webapi.Blob.fromText("blob-frame", .{ .type = "text/plain" });
        defer blob.release();
        ws.sendBlob(blob);
        ws.sendHandle(blob.handle);

        const ab = webapi.createStandaloneUint8Array("abc");
        defer ab.release();
        ws.sendArrayBuffer(ab);

        const Ctx = struct {
            fn onOpen(_: *@This(), _: Event) void {}
            fn onMsg(_: *@This(), _: WebSocket.MessageEvent) void {}
            fn onClose(_: *@This(), _: WebSocket.CloseEvent) void {}
            fn onErr(_: *@This(), _: Event) void {}
        };
        var ctx: Ctx = .{};
        ws.addEventListener("open", Ctx, &ctx, Ctx.onOpen);
        ws.addEventListener("message", Ctx, &ctx, Ctx.onMsg);
        ws.addEventListener("close", Ctx, &ctx, Ctx.onClose);
        ws.addEventListener("error", Ctx, &ctx, Ctx.onErr);

        ws.close();
        ws.closeWithCode(.normal_closure, "bye");
        ws.closeWithCode(.going_away, null);
        ws.closeWithOptions(.{ .code = 1000, .reason = "done" });
        ws.closeWithOptions(.{});

        const msg_ev = WebSocket.MessageEvent.fromHandle(Mock.allocHandle("MessageEvent"));
        defer msg_ev.release();
        _ = msg_ev.dataKind();
        _ = msg_ev.dataText(&buf);
        const txt = try msg_ev.dataTextAlloc(alloc);
        if (txt.len > 0) alloc.free(txt);
        _ = msg_ev.dataString(&buf);
        const ds = try msg_ev.dataStringAlloc(alloc);
        if (ds.len > 0) alloc.free(ds);
        _ = try msg_ev.dataBytes(&buf);
        const db = try msg_ev.dataBytesAlloc(alloc);
        alloc.free(db);
        const dblob = msg_ev.dataBlob();
        dblob.release();

        const close_ev = WebSocket.CloseEvent.fromHandle(Mock.allocHandle("CloseEvent"));
        defer close_ev.release();
        _ = close_ev.code();
        _ = close_ev.closeCode();
        _ = close_ev.wasClean();
        _ = close_ev.reason(&buf);
        const r_alloc = try close_ev.reasonAlloc(alloc);
        if (r_alloc.len > 0) alloc.free(r_alloc);
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.WebGPU, Navigator.gpu, WorkerNavigator.gpu, and GPUUncapturedErrorEvent without handle leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const WebGPU = webapi.WebGPU;
        const Event = webapi.Event;

        try std.testing.expect(WebGPU.null.isNull());
        try std.testing.expect(WebGPU.Adapter.null.isNull());
        try std.testing.expect(WebGPU.Device.null.isNull());
        try std.testing.expect(WebGPU.Queue.null.isNull());
        try std.testing.expect(WebGPU.CanvasContext.null.isNull());
        try std.testing.expect(WebGPU.Buffer.null.isNull());
        try std.testing.expect(WebGPU.Texture.null.isNull());
        try std.testing.expect(WebGPU.TextureView.null.isNull());
        try std.testing.expect(WebGPU.Sampler.null.isNull());
        try std.testing.expect(WebGPU.ShaderModule.null.isNull());
        try std.testing.expect(WebGPU.BindGroupLayout.null.isNull());
        try std.testing.expect(WebGPU.BindGroup.null.isNull());
        try std.testing.expect(WebGPU.PipelineLayout.null.isNull());
        try std.testing.expect(WebGPU.RenderPipeline.null.isNull());
        try std.testing.expect(WebGPU.ComputePipeline.null.isNull());
        try std.testing.expect(WebGPU.QuerySet.null.isNull());
        try std.testing.expect(WebGPU.CommandEncoder.null.isNull());
        try std.testing.expect(WebGPU.CommandBuffer.null.isNull());
        try std.testing.expect(WebGPU.RenderPassEncoder.null.isNull());
        try std.testing.expect(WebGPU.ComputePassEncoder.null.isNull());
        try std.testing.expect(WebGPU.RenderBundle.null.isNull());
        try std.testing.expect(WebGPU.RenderBundleEncoder.null.isNull());
        try std.testing.expect(WebGPU.Error.null.isNull());
        try std.testing.expect(WebGPU.DeviceLostInfo.null.isNull());
        try std.testing.expect(
            Event.EventFor("uncapturederror") == Event.GPUUncapturedErrorEvent,
        );

        _ = WebGPU.isSupported();
        const gpu = WebGPU.fromNavigator();
        defer gpu.release();
        try std.testing.expect(!gpu.isNull());

        const nav = dom.window().navigator();
        defer nav.release();
        const nav_gpu = nav.gpu();
        nav_gpu.release();

        const w_nav = webapi.Worker.WorkerNavigator.fromHandle(
            Mock.allocHandle("WorkerNavigator"),
        );
        defer w_nav.release();
        const w_gpu = w_nav.gpu();
        w_gpu.release();

        var buf: [64]u8 = undefined;
        _ = gpu.getPreferredCanvasFormat();
        _ = gpu.getPreferredCanvasFormatRaw(&buf);

        const wgsl_feats = gpu.wgslLanguageFeatures();
        defer wgsl_feats.release();
        _ = wgsl_feats.has("readonly_and_readwrite_storage_textures");
        _ = wgsl_feats.size();

        const Ctx = struct {
            fn onAdapter(_: *@This(), maybe_a: ?WebGPU.Adapter) void {
                if (maybe_a) |a| a.release();
            }
            fn onAdapterUnowned(_: *@This(), _: ?WebGPU.Adapter) void {}
            fn onDevice(_: *@This(), d: WebGPU.Device) void {
                d.release();
            }
            fn onErrorScope(_: *@This(), maybe_err: ?WebGPU.Error) void {
                if (maybe_err) |e| e.release();
            }
            fn onCompInfo(_: *@This(), ci: WebGPU.CompilationInfo) void {
                ci.release();
            }
            fn onLost(_: *@This(), info: WebGPU.DeviceLostInfo) void {
                info.release();
            }
            fn onRP(_: *@This(), rp: WebGPU.RenderPipeline) void {
                rp.release();
            }
            fn onCP(_: *@This(), cp: WebGPU.ComputePipeline) void {
                cp.release();
            }
            fn onVoid(_: *@This()) void {}
            fn onReject(_: *@This(), _: zjb.Handle) void {}
            fn onUncaptured(
                _: *@This(),
                ev: Event.GPUUncapturedErrorEvent,
            ) void {
                const e = ev.gpuError();
                if (!e.isNull()) e.release();
            }
        };
        var ctx: Ctx = .{};

        const adapter_p = gpu.requestAdapter(.{
            .power_preference = .@"high-performance",
            .force_fallback_adapter = true,
            .feature_level = "core",
        });
        adapter_p.thenFnOwned(Ctx, &ctx, Ctx.onAdapter, Ctx.onReject);
        adapter_p.release();

        const adapter_p2 = gpu.requestAdapter(null);
        adapter_p2.thenFn(Ctx, &ctx, Ctx.onAdapterUnowned, null);
        adapter_p2.release();

        const adapter = WebGPU.Adapter.fromHandle(Mock.allocHandle("GPUAdapter"));
        defer adapter.release();
        const a_feats = adapter.features();
        defer a_feats.release();
        _ = a_feats.has("timestamp-query");
        const a_lims = adapter.limits();
        defer a_lims.release();
        _ = a_lims.maxTextureDimension2D();
        _ = a_lims.maxTextureDimension3D();
        _ = a_lims.maxBufferSize();
        _ = a_lims.maxStorageBufferBindingSize();
        _ = a_lims.maxUniformBufferBindingSize();
        _ = a_lims.maxComputeWorkgroupSizeX();
        _ = a_lims.maxComputeInvocationsPerWorkgroup();
        _ = a_lims.getU32("maxBindGroups");
        _ = a_lims.getU64("maxBufferSize");

        const a_info = adapter.info();
        defer a_info.release();
        _ = a_info.vendor(&buf);
        _ = a_info.architecture(&buf);
        _ = a_info.device(&buf);
        _ = a_info.description(&buf);
        _ = a_info.subgroupMinSize();
        _ = a_info.subgroupMaxSize();
        _ = a_info.isFallbackAdapter();
        _ = adapter.isFallbackAdapter();

        const dev_p = adapter.requestDevice(.{
            .label = "main_device",
            .required_features = &.{"timestamp-query"},
            .required_limits = &.{.{
                .name = "maxBufferSize",
                .value = 1024 * 1024,
            }},
            .default_queue_label = "main_queue",
        });
        dev_p.thenFnOwned(Ctx, &ctx, Ctx.onDevice, null);
        dev_p.release();

        const device = WebGPU.Device.fromHandle(Mock.allocHandle("GPUDevice"));
        defer device.release();
        device.setLabel("dev");
        _ = device.label(&buf);
        const d_feats = device.features();
        d_feats.release();
        const d_lims = device.limits();
        d_lims.release();
        const lost_p = device.lost();
        lost_p.thenFnOwned(Ctx, &ctx, Ctx.onLost, null);
        lost_p.release();
        device.pushErrorScope(.validation);
        const err_p = device.popErrorScope();
        err_p.thenFnOwned(Ctx, &ctx, Ctx.onErrorScope, null);
        err_p.release();
        device.addEventListener("uncapturederror", Ctx, &ctx, Ctx.onUncaptured);

        const gpu_err_ev = Event.GPUUncapturedErrorEvent.fromHandle(
            Mock.allocHandle("GPUUncapturedErrorEvent"),
        );
        defer gpu_err_ev.release();
        const ev_err = gpu_err_ev.gpuError();
        defer ev_err.release();
        _ = ev_err.message(&buf);

        const lost_info = WebGPU.DeviceLostInfo.fromHandle(
            Mock.allocHandle("GPUDeviceLostInfo"),
        );
        defer lost_info.release();
        _ = lost_info.reason();
        _ = lost_info.message(&buf);

        const canvas_el = dom.document().createElement("canvas");
        defer canvas_el.release();
        const canvas_ctx = WebGPU.CanvasContext.fromCanvas(canvas_el);
        defer canvas_ctx.release();
        canvas_ctx.configure(.{
            .device = device,
            .format = .bgra8unorm,
            .usage = WebGPU.TextureUsage.RENDER_ATTACHMENT |
                WebGPU.TextureUsage.COPY_SRC,
            .view_formats = &.{.@"bgra8unorm-srgb"},
            .alpha_mode = .premultiplied,
        });
        const ctx_canvas = canvas_ctx.canvas();
        ctx_canvas.release();
        const cur_tex = canvas_ctx.getCurrentTexture();
        cur_tex.release();
        canvas_ctx.unconfigure();

        const queue = device.queue();
        defer queue.release();
        queue.setLabel("q");
        _ = queue.label(&buf);

        const vbuf = device.createBuffer(.{
            .label = "vbuf",
            .size = 64,
            .usage = WebGPU.BufferUsage.VERTEX |
                WebGPU.BufferUsage.COPY_DST |
                WebGPU.BufferUsage.MAP_READ,
            .mapped_at_creation = true,
        });
        defer vbuf.release();
        vbuf.setLabel("vb");
        _ = vbuf.label(&buf);
        _ = vbuf.size();
        _ = vbuf.usage();
        _ = vbuf.mapState();
        vbuf.writeMappedRange(0, "hello-gpu");
        var read_back: [9]u8 = @splat(0);
        vbuf.readMappedRange(0, &read_back);
        vbuf.unmap();
        const map_p = vbuf.mapAsync(WebGPU.MapMode.READ, 0, 64);
        map_p.thenFn(Ctx, &ctx, Ctx.onVoid, null);
        map_p.release();

        const tex = device.createTexture(.{
            .label = "tex",
            .size = .{ .width = 64, .height = 64, .depth_or_array_layers = 1 },
            .mip_level_count = 1,
            .sample_count = 1,
            .dimension = .@"2d",
            .format = .rgba8unorm,
            .usage = WebGPU.TextureUsage.TEXTURE_BINDING |
                WebGPU.TextureUsage.COPY_DST |
                WebGPU.TextureUsage.RENDER_ATTACHMENT,
            .view_formats = &.{.@"rgba8unorm-srgb"},
        });
        defer tex.release();
        tex.setLabel("t0");
        _ = tex.label(&buf);
        _ = tex.width();
        _ = tex.height();
        _ = tex.depthOrArrayLayers();
        _ = tex.mipLevelCount();
        _ = tex.sampleCount();
        _ = tex.dimension();
        _ = tex.format();
        _ = tex.usage();

        const tview = tex.createView(.{
            .label = "tv",
            .format = .rgba8unorm,
            .dimension = .@"2d",
            .aspect = .all,
            .base_mip_level = 0,
            .mip_level_count = 1,
            .base_array_layer = 0,
            .array_layer_count = 1,
        });
        defer tview.release();
        tview.setLabel("tv0");
        _ = tview.label(&buf);

        const sampler = device.createSampler(.{
            .label = "samp",
            .address_mode_u = .repeat,
            .mag_filter = .linear,
            .min_filter = .linear,
            .mipmap_filter = .linear,
            .compare = .@"less-equal",
            .max_anisotropy = 4,
        });
        defer sampler.release();
        sampler.setLabel("s0");
        _ = sampler.label(&buf);

        const shader = device.createShaderModule(.{
            .label = "wgsl",
            .code = "@compute @workgroup_size(1) fn main() {}",
        });
        defer shader.release();
        shader.setLabel("sh0");
        _ = shader.label(&buf);
        const ci_p = shader.getCompilationInfo();
        ci_p.thenFnOwned(Ctx, &ctx, Ctx.onCompInfo, null);
        ci_p.release();

        const comp_info = WebGPU.CompilationInfo.fromHandle(
            Mock.allocHandle("GPUCompilationInfo"),
        );
        defer comp_info.release();
        _ = comp_info.messageCount();
        var msg_it = comp_info.iterate();
        while (msg_it.next()) |m| m.release();
        const comp_msg = WebGPU.CompilationMessage.fromHandle(
            Mock.allocHandle("GPUCompilationMessage"),
        );
        defer comp_msg.release();
        _ = comp_msg.message(&buf);
        _ = comp_msg.msgType();
        _ = comp_msg.lineNum();
        _ = comp_msg.linePos();
        _ = comp_msg.offset();
        _ = comp_msg.length();

        const bgl = device.createBindGroupLayout(.{
            .label = "bgl",
            .entries = &.{
                .{
                    .binding = 0,
                    .visibility = WebGPU.ShaderStage.VERTEX |
                        WebGPU.ShaderStage.FRAGMENT |
                        WebGPU.ShaderStage.COMPUTE,
                    .buffer = .{
                        .type = .uniform,
                        .has_dynamic_offset = true,
                        .min_binding_size = 16,
                    },
                },
                .{
                    .binding = 1,
                    .visibility = WebGPU.ShaderStage.FRAGMENT,
                    .sampler = .{ .type = .filtering },
                },
                .{
                    .binding = 2,
                    .visibility = WebGPU.ShaderStage.FRAGMENT,
                    .texture = .{ .sample_type = .float },
                },
                .{
                    .binding = 3,
                    .visibility = WebGPU.ShaderStage.COMPUTE,
                    .storage_texture = .{
                        .access = .@"write-only",
                        .format = .rgba8unorm,
                    },
                },
            },
        });
        defer bgl.release();
        bgl.setLabel("bgl0");
        _ = bgl.label(&buf);

        const bg = device.createBindGroup(.{
            .label = "bg",
            .layout = bgl,
            .entries = &.{
                .{
                    .binding = 0,
                    .resource = .{ .buffer = .{
                        .buffer = vbuf,
                        .offset = 0,
                        .size = 64,
                    } },
                },
                .{ .binding = 1, .resource = .{ .sampler = sampler } },
                .{ .binding = 2, .resource = .{ .texture_view = tview } },
            },
        });
        defer bg.release();
        bg.setLabel("bg0");
        _ = bg.label(&buf);

        const pl = device.createPipelineLayout(.{
            .label = "pl",
            .bind_group_layouts = &.{bgl},
        });
        defer pl.release();
        pl.setLabel("pl0");
        _ = pl.label(&buf);

        const rp_desc: WebGPU.RenderPipeline.Descriptor = .{
            .label = "rp",
            .layout = .{ .explicit = pl },
            .vertex = .{
                .module = shader,
                .entry_point = "vs_main",
                .buffers = &.{.{
                    .array_stride = 12,
                    .step_mode = .vertex,
                    .attributes = &.{.{
                        .format = .float32x3,
                        .offset = 0,
                        .shader_location = 0,
                    }},
                }},
            },
            .primitive = .{
                .topology = .@"triangle-list",
                .front_face = .ccw,
                .cull_mode = .back,
            },
            .depth_stencil = .{
                .format = .depth24plus,
                .depth_write_enabled = true,
                .depth_compare = .less,
                .stencil_front = .{},
                .stencil_back = .{},
            },
            .multisample = .{ .count = 1 },
            .fragment = .{
                .module = shader,
                .entry_point = "fs_main",
                .targets = &.{.{
                    .format = .bgra8unorm,
                    .blend = .{
                        .color = .{
                            .src_factor = .@"src-alpha",
                            .dst_factor = .@"one-minus-src-alpha",
                        },
                        .alpha = .{},
                    },
                }},
            },
        };
        const rp = device.createRenderPipeline(rp_desc);
        defer rp.release();
        rp.setLabel("rp0");
        _ = rp.label(&buf);
        const rp_bgl = rp.getBindGroupLayout(0);
        rp_bgl.release();
        const rp_async = device.createRenderPipelineAsync(rp_desc);
        rp_async.thenFnOwned(Ctx, &ctx, Ctx.onRP, null);
        rp_async.release();

        const cp_desc: WebGPU.ComputePipeline.Descriptor = .{
            .label = "cp",
            .layout = .auto,
            .compute = .{ .module = shader, .entry_point = "main" },
        };
        const cp = device.createComputePipeline(cp_desc);
        defer cp.release();
        cp.setLabel("cp0");
        _ = cp.label(&buf);
        const cp_bgl = cp.getBindGroupLayout(0);
        cp_bgl.release();
        const cp_async = device.createComputePipelineAsync(cp_desc);
        cp_async.thenFnOwned(Ctx, &ctx, Ctx.onCP, null);
        cp_async.release();

        const qs = device.createQuerySet(.{
            .label = "qs",
            .query_type = .occlusion,
            .count = 4,
        });
        defer qs.release();
        qs.setLabel("qs0");
        _ = qs.label(&buf);
        _ = qs.queryType();
        _ = qs.count();

        const rbe = device.createRenderBundleEncoder(.{
            .label = "rbe",
            .color_formats = &.{.bgra8unorm},
            .depth_stencil_format = .depth24plus,
        });
        defer rbe.release();
        rbe.setLabel("rbe0");
        _ = rbe.label(&buf);
        rbe.setPipeline(rp);
        rbe.setBindGroup(0, bg, &.{0});
        rbe.setVertexBuffer(0, vbuf, 0, null);
        rbe.setIndexBuffer(vbuf, .uint16, 0, null);
        rbe.draw(3, 1, 0, 0);
        rbe.drawIndexed(3, 1, 0, 0, 0);
        rbe.drawIndirect(vbuf, 0);
        rbe.drawIndexedIndirect(vbuf, 0);
        rbe.pushDebugGroup("rb_grp");
        rbe.insertDebugMarker("rb_mark");
        rbe.popDebugGroup();
        const bundle = rbe.finish(.{ .label = "bundle" });
        defer bundle.release();
        bundle.setLabel("b0");
        _ = bundle.label(&buf);

        const enc = device.createCommandEncoder(.{ .label = "enc" });
        defer enc.release();
        enc.setLabel("enc0");
        _ = enc.label(&buf);

        const rpass = enc.beginRenderPass(.{
            .label = "rp_pass",
            .color_attachments = &.{.{
                .view = tview,
                .clear_value = .{ .r = 0.1, .g = 0.2, .b = 0.3, .a = 1.0 },
                .load_op = .clear,
                .store_op = .store,
            }},
            .depth_stencil_attachment = .{
                .view = tview,
                .depth_clear_value = 1.0,
                .depth_load_op = .clear,
                .depth_store_op = .store,
            },
            .occlusion_query_set = qs,
        });
        rpass.setLabel("rpass0");
        _ = rpass.label(&buf);
        rpass.setPipeline(rp);
        rpass.setBindGroup(0, bg, &.{0});
        rpass.setVertexBuffer(0, vbuf, 0, 64);
        rpass.setIndexBuffer(vbuf, .uint32, 0, 64);
        rpass.setViewport(0, 0, 64, 64, 0, 1);
        rpass.setScissorRect(0, 0, 64, 64);
        rpass.setBlendConstant(.{ .r = 1, .g = 1, .b = 1, .a = 1 });
        rpass.setStencilReference(1);
        rpass.beginOcclusionQuery(0);
        rpass.draw(3, 1, 0, 0);
        rpass.drawIndexed(3, 1, 0, 0, 0);
        rpass.drawIndirect(vbuf, 0);
        rpass.drawIndexedIndirect(vbuf, 0);
        rpass.endOcclusionQuery();
        rpass.executeBundles(&.{bundle});
        rpass.pushDebugGroup("rp_grp");
        rpass.insertDebugMarker("rp_mark");
        rpass.popDebugGroup();
        rpass.end();
        rpass.release();

        const cpass = enc.beginComputePass(.{
            .label = "cp_pass",
            .timestamp_writes = .{
                .query_set = qs,
                .beginning_of_pass_write_index = 0,
                .end_of_pass_write_index = 1,
            },
        });
        cpass.setLabel("cpass0");
        _ = cpass.label(&buf);
        cpass.setPipeline(cp);
        cpass.setBindGroup(0, bg, &.{0});
        cpass.dispatchWorkgroups(1, 1, 1);
        cpass.dispatchWorkgroupsIndirect(vbuf, 0);
        cpass.pushDebugGroup("cp_grp");
        cpass.insertDebugMarker("cp_mark");
        cpass.popDebugGroup();
        cpass.end();
        cpass.release();

        enc.copyBufferToBuffer(vbuf, 0, vbuf, 0, 16);
        enc.copyBufferToTexture(
            .{ .buffer = vbuf.handle, .bytes_per_row = 256, .rows_per_image = 1 },
            .{ .texture = tex.handle, .origin = .{}, .aspect = .all },
            .{ .width = 1, .height = 1, .depth_or_array_layers = 1 },
        );
        enc.copyTextureToBuffer(
            .{ .texture = tex.handle },
            .{ .buffer = vbuf.handle, .bytes_per_row = 256 },
            .{ .width = 1, .height = 1 },
        );
        enc.copyTextureToTexture(
            .{ .texture = tex.handle },
            .{ .texture = tex.handle },
            .{ .width = 1, .height = 1 },
        );
        enc.clearBuffer(vbuf, 0, null);
        enc.resolveQuerySet(qs, 0, 2, vbuf, 0);
        enc.pushDebugGroup("enc_grp");
        enc.insertDebugMarker("enc_mark");
        enc.popDebugGroup();

        const cmd = enc.finish(.{ .label = "cmd" });
        defer cmd.release();
        cmd.setLabel("cmd0");
        _ = cmd.label(&buf);

        const data = [_]f32{ 1.0, 2.0, 3.0, 4.0 };
        queue.writeBufferSlice(vbuf, 0, &data);
        queue.writeTexture(
            .{ .texture = tex.handle },
            "abcd",
            .{ .offset = 0, .bytes_per_row = 256, .rows_per_image = 1 },
            .{ .width = 1, .height = 1 },
        );
        queue.copyExternalImageToTexture(
            .{ .source = canvas_el.handle, .origin = .{}, .flip_y = true },
            .{ .texture = tex.handle, .premultiplied_alpha = true },
            .{ .width = 1, .height = 1 },
        );
        queue.submit(&.{cmd});
        const done_p = queue.onSubmittedWorkDone();
        done_p.thenFn(Ctx, &ctx, Ctx.onVoid, null);
        done_p.release();

        qs.destroy();
        tex.destroy();
        vbuf.destroy();
        device.destroy();
    }
    try Mock.assertNoHandleLeaks();
}

test "webapi.WebGPU, Navigator.gpu, WorkerNavigator.gpu, and GPUUncapturedErrorEvent without handle leaks" {
    const warmup = webapi.codec.encode(zjb.constString("").asHandle());
    warmup.release();

    Mock.reset();
    {
        const WebGPU = webapi.WebGPU;
        const Event = webapi.Event;

        try std.testing.expect(WebGPU.null.isNull());
        try std.testing.expect(WebGPU.Adapter.null.isNull());
        try std.testing.expect(WebGPU.Device.null.isNull());
        try std.testing.expect(WebGPU.Queue.null.isNull());
        try std.testing.expect(WebGPU.CanvasContext.null.isNull());
        try std.testing.expect(WebGPU.Buffer.null.isNull());
        try std.testing.expect(WebGPU.Texture.null.isNull());
        try std.testing.expect(WebGPU.TextureView.null.isNull());
        try std.testing.expect(WebGPU.Sampler.null.isNull());
        try std.testing.expect(WebGPU.ShaderModule.null.isNull());
        try std.testing.expect(WebGPU.BindGroupLayout.null.isNull());
        try std.testing.expect(WebGPU.BindGroup.null.isNull());
        try std.testing.expect(WebGPU.PipelineLayout.null.isNull());
        try std.testing.expect(WebGPU.RenderPipeline.null.isNull());
        try std.testing.expect(WebGPU.ComputePipeline.null.isNull());
        try std.testing.expect(WebGPU.QuerySet.null.isNull());
        try std.testing.expect(WebGPU.CommandEncoder.null.isNull());
        try std.testing.expect(WebGPU.CommandBuffer.null.isNull());
        try std.testing.expect(WebGPU.RenderPassEncoder.null.isNull());
        try std.testing.expect(WebGPU.ComputePassEncoder.null.isNull());
        try std.testing.expect(WebGPU.RenderBundle.null.isNull());
        try std.testing.expect(WebGPU.RenderBundleEncoder.null.isNull());
        try std.testing.expect(WebGPU.Error.null.isNull());
        try std.testing.expect(WebGPU.DeviceLostInfo.null.isNull());
        try std.testing.expect(
            Event.EventFor("uncapturederror") == Event.GPUUncapturedErrorEvent,
        );

        _ = WebGPU.isSupported();
        const gpu = WebGPU.fromNavigator();
        defer gpu.release();
        try std.testing.expect(!gpu.isNull());

        const nav = dom.window().navigator();
        defer nav.release();
        const nav_gpu = nav.gpu();
        nav_gpu.release();

        const w_nav = webapi.Worker.WorkerNavigator.fromHandle(
            Mock.allocHandle("WorkerNavigator"),
        );
        defer w_nav.release();
        const w_gpu = w_nav.gpu();
        w_gpu.release();

        var buf: [64]u8 = undefined;
        _ = gpu.getPreferredCanvasFormat();
        _ = gpu.getPreferredCanvasFormatRaw(&buf);

        const wgsl_feats = gpu.wgslLanguageFeatures();
        defer wgsl_feats.release();
        _ = wgsl_feats.has("readonly_and_readwrite_storage_textures");
        _ = wgsl_feats.size();

        const Ctx = struct {
            fn onAdapter(_: *@This(), maybe_a: ?WebGPU.Adapter) void {
                if (maybe_a) |a| a.release();
            }
            fn onAdapterUnowned(_: *@This(), _: ?WebGPU.Adapter) void {}
            fn onDevice(_: *@This(), d: WebGPU.Device) void {
                d.release();
            }
            fn onErrorScope(_: *@This(), maybe_err: ?WebGPU.Error) void {
                if (maybe_err) |e| e.release();
            }
            fn onCompInfo(_: *@This(), ci: WebGPU.CompilationInfo) void {
                ci.release();
            }
            fn onLost(_: *@This(), info: WebGPU.DeviceLostInfo) void {
                info.release();
            }
            fn onRP(_: *@This(), rp: WebGPU.RenderPipeline) void {
                rp.release();
            }
            fn onCP(_: *@This(), cp: WebGPU.ComputePipeline) void {
                cp.release();
            }
            fn onVoid(_: *@This()) void {}
            fn onReject(_: *@This(), _: zjb.Handle) void {}
            fn onUncaptured(
                _: *@This(),
                ev: Event.GPUUncapturedErrorEvent,
            ) void {
                const e = ev.gpuError();
                if (!e.isNull()) e.release();
            }
        };
        var ctx: Ctx = .{};

        const adapter_p = gpu.requestAdapter(.{
            .power_preference = .@"high-performance",
            .force_fallback_adapter = true,
            .feature_level = "core",
        });
        adapter_p.thenFnOwned(Ctx, &ctx, Ctx.onAdapter, Ctx.onReject);
        adapter_p.release();

        const adapter_p2 = gpu.requestAdapter(null);
        adapter_p2.thenFn(Ctx, &ctx, Ctx.onAdapterUnowned, null);
        adapter_p2.release();

        const adapter = WebGPU.Adapter.fromHandle(Mock.allocHandle("GPUAdapter"));
        defer adapter.release();
        const a_feats = adapter.features();
        defer a_feats.release();
        _ = a_feats.has("timestamp-query");
        const a_lims = adapter.limits();
        defer a_lims.release();
        _ = a_lims.maxTextureDimension2D();
        _ = a_lims.maxTextureDimension3D();
        _ = a_lims.maxBufferSize();
        _ = a_lims.maxStorageBufferBindingSize();
        _ = a_lims.maxUniformBufferBindingSize();
        _ = a_lims.maxComputeWorkgroupSizeX();
        _ = a_lims.maxComputeInvocationsPerWorkgroup();
        _ = a_lims.getU32("maxBindGroups");
        _ = a_lims.getU64("maxBufferSize");

        const a_info = adapter.info();
        defer a_info.release();
        _ = a_info.vendor(&buf);
        _ = a_info.architecture(&buf);
        _ = a_info.device(&buf);
        _ = a_info.description(&buf);
        _ = a_info.subgroupMinSize();
        _ = a_info.subgroupMaxSize();
        _ = a_info.isFallbackAdapter();
        _ = adapter.isFallbackAdapter();

        const dev_p = adapter.requestDevice(.{
            .label = "main_device",
            .required_features = &.{"timestamp-query"},
            .required_limits = &.{.{
                .name = "maxBufferSize",
                .value = 1024 * 1024,
            }},
            .default_queue_label = "main_queue",
        });
        dev_p.thenFnOwned(Ctx, &ctx, Ctx.onDevice, null);
        dev_p.release();

        const device = WebGPU.Device.fromHandle(Mock.allocHandle("GPUDevice"));
        defer device.release();
        device.setLabel("dev");
        _ = device.label(&buf);
        const d_feats = device.features();
        d_feats.release();
        const d_lims = device.limits();
        d_lims.release();
        const lost_p = device.lost();
        lost_p.thenFnOwned(Ctx, &ctx, Ctx.onLost, null);
        lost_p.release();
        device.pushErrorScope(.validation);
        const err_p = device.popErrorScope();
        err_p.thenFnOwned(Ctx, &ctx, Ctx.onErrorScope, null);
        err_p.release();
        device.addEventListener("uncapturederror", Ctx, &ctx, Ctx.onUncaptured);

        const gpu_err_ev = Event.GPUUncapturedErrorEvent.fromHandle(
            Mock.allocHandle("GPUUncapturedErrorEvent"),
        );
        defer gpu_err_ev.release();
        const ev_err = gpu_err_ev.gpuError();
        defer ev_err.release();
        _ = ev_err.message(&buf);

        const lost_info = WebGPU.DeviceLostInfo.fromHandle(
            Mock.allocHandle("GPUDeviceLostInfo"),
        );
        defer lost_info.release();
        _ = lost_info.reason();
        _ = lost_info.message(&buf);

        const canvas_el = dom.document().createElement("canvas");
        defer canvas_el.release();
        const canvas_ctx = WebGPU.CanvasContext.fromCanvas(canvas_el);
        defer canvas_ctx.release();
        canvas_ctx.configure(.{
            .device = device,
            .format = .bgra8unorm,
            .usage = WebGPU.TextureUsage.RENDER_ATTACHMENT |
                WebGPU.TextureUsage.COPY_SRC,
            .view_formats = &.{.@"bgra8unorm-srgb"},
            .alpha_mode = .premultiplied,
        });
        const ctx_canvas = canvas_ctx.canvas();
        ctx_canvas.release();
        const cur_tex = canvas_ctx.getCurrentTexture();
        cur_tex.release();
        canvas_ctx.unconfigure();

        const queue = device.queue();
        defer queue.release();
        queue.setLabel("q");
        _ = queue.label(&buf);

        const vbuf = device.createBuffer(.{
            .label = "vbuf",
            .size = 64,
            .usage = WebGPU.BufferUsage.VERTEX |
                WebGPU.BufferUsage.COPY_DST |
                WebGPU.BufferUsage.MAP_READ,
            .mapped_at_creation = true,
        });
        defer vbuf.release();
        vbuf.setLabel("vb");
        _ = vbuf.label(&buf);
        _ = vbuf.size();
        _ = vbuf.usage();
        _ = vbuf.mapState();
        vbuf.writeMappedRange(0, "hello-gpu");
        var read_back: [9]u8 = @splat(0);
        vbuf.readMappedRange(0, &read_back);
        vbuf.unmap();
        const map_p = vbuf.mapAsync(WebGPU.MapMode.READ, 0, 64);
        map_p.thenFn(Ctx, &ctx, Ctx.onVoid, null);
        map_p.release();

        const tex = device.createTexture(.{
            .label = "tex",
            .size = .{ .width = 64, .height = 64, .depth_or_array_layers = 1 },
            .mip_level_count = 1,
            .sample_count = 1,
            .dimension = .@"2d",
            .format = .rgba8unorm,
            .usage = WebGPU.TextureUsage.TEXTURE_BINDING |
                WebGPU.TextureUsage.COPY_DST |
                WebGPU.TextureUsage.RENDER_ATTACHMENT,
            .view_formats = &.{.@"rgba8unorm-srgb"},
        });
        defer tex.release();
        tex.setLabel("t0");
        _ = tex.label(&buf);
        _ = tex.width();
        _ = tex.height();
        _ = tex.depthOrArrayLayers();
        _ = tex.mipLevelCount();
        _ = tex.sampleCount();
        _ = tex.dimension();
        _ = tex.format();
        _ = tex.usage();

        const tview = tex.createView(.{
            .label = "tv",
            .format = .rgba8unorm,
            .dimension = .@"2d",
            .aspect = .all,
            .base_mip_level = 0,
            .mip_level_count = 1,
            .base_array_layer = 0,
            .array_layer_count = 1,
        });
        defer tview.release();
        tview.setLabel("tv0");
        _ = tview.label(&buf);

        const sampler = device.createSampler(.{
            .label = "samp",
            .address_mode_u = .repeat,
            .mag_filter = .linear,
            .min_filter = .linear,
            .mipmap_filter = .linear,
            .compare = .@"less-equal",
            .max_anisotropy = 4,
        });
        defer sampler.release();
        sampler.setLabel("s0");
        _ = sampler.label(&buf);

        const shader = device.createShaderModule(.{
            .label = "wgsl",
            .code = "@compute @workgroup_size(1) fn main() {}",
        });
        defer shader.release();
        shader.setLabel("sh0");
        _ = shader.label(&buf);
        const ci_p = shader.getCompilationInfo();
        ci_p.thenFnOwned(Ctx, &ctx, Ctx.onCompInfo, null);
        ci_p.release();

        const comp_info = WebGPU.CompilationInfo.fromHandle(
            Mock.allocHandle("GPUCompilationInfo"),
        );
        defer comp_info.release();
        _ = comp_info.messageCount();
        var msg_it = comp_info.iterate();
        while (msg_it.next()) |m| m.release();
        const comp_msg = WebGPU.CompilationMessage.fromHandle(
            Mock.allocHandle("GPUCompilationMessage"),
        );
        defer comp_msg.release();
        _ = comp_msg.message(&buf);
        _ = comp_msg.msgType();
        _ = comp_msg.lineNum();
        _ = comp_msg.linePos();
        _ = comp_msg.offset();
        _ = comp_msg.length();

        const bgl = device.createBindGroupLayout(.{
            .label = "bgl",
            .entries = &.{
                .{
                    .binding = 0,
                    .visibility = WebGPU.ShaderStage.VERTEX |
                        WebGPU.ShaderStage.FRAGMENT |
                        WebGPU.ShaderStage.COMPUTE,
                    .buffer = .{
                        .@"type" = .uniform,
                        .has_dynamic_offset = true,
                        .min_binding_size = 16,
                    },
                },
                .{
                    .binding = 1,
                    .visibility = WebGPU.ShaderStage.FRAGMENT,
                    .sampler = .{ .@"type" = .filtering },
                },
                .{
                    .binding = 2,
                    .visibility = WebGPU.ShaderStage.FRAGMENT,
                    .texture = .{ .sample_type = .float },
                },
                .{
                    .binding = 3,
                    .visibility = WebGPU.ShaderStage.COMPUTE,
                    .storage_texture = .{
                        .access = .@"write-only",
                        .format = .rgba8unorm,
                    },
                },
            },
        });
        defer bgl.release();
        bgl.setLabel("bgl0");
        _ = bgl.label(&buf);

        const bg = device.createBindGroup(.{
            .label = "bg",
            .layout = bgl,
            .entries = &.{
                .{
                    .binding = 0,
                    .resource = .{ .buffer = .{
                        .buffer = vbuf,
                        .offset = 0,
                        .size = 64,
                    } },
                },
                .{ .binding = 1, .resource = .{ .sampler = sampler } },
                .{ .binding = 2, .resource = .{ .texture_view = tview } },
            },
        });
        defer bg.release();
        bg.setLabel("bg0");
        _ = bg.label(&buf);

        const pl = device.createPipelineLayout(.{
            .label = "pl",
            .bind_group_layouts = &.{bgl},
        });
        defer pl.release();
        pl.setLabel("pl0");
        _ = pl.label(&buf);

        const rp_desc: WebGPU.RenderPipeline.Descriptor = .{
            .label = "rp",
            .layout = .{ .explicit = pl },
            .vertex = .{
                .module = shader,
                .entry_point = "vs_main",
                .buffers = &.{.{
                    .array_stride = 12,
                    .step_mode = .vertex,
                    .attributes = &.{.{
                        .format = .float32x3,
                        .offset = 0,
                        .shader_location = 0,
                    }},
                }},
            },
            .primitive = .{
                .topology = .@"triangle-list",
                .front_face = .ccw,
                .cull_mode = .back,
            },
            .depth_stencil = .{
                .format = .depth24plus,
                .depth_write_enabled = true,
                .depth_compare = .less,
                .stencil_front = .{},
                .stencil_back = .{},
            },
            .multisample = .{ .count = 1 },
            .fragment = .{
                .module = shader,
                .entry_point = "fs_main",
                .targets = &.{.{
                    .format = .bgra8unorm,
                    .blend = .{
                        .color = .{
                            .src_factor = .@"src-alpha",
                            .dst_factor = .@"one-minus-src-alpha",
                        },
                        .alpha = .{},
                    },
                }},
            },
        };
        const rp = device.createRenderPipeline(rp_desc);
        defer rp.release();
        rp.setLabel("rp0");
        _ = rp.label(&buf);
        const rp_bgl = rp.getBindGroupLayout(0);
        rp_bgl.release();
        const rp_async = device.createRenderPipelineAsync(rp_desc);
        rp_async.thenFnOwned(Ctx, &ctx, Ctx.onRP, null);
        rp_async.release();

        const cp_desc: WebGPU.ComputePipeline.Descriptor = .{
            .label = "cp",
            .layout = .auto,
            .compute = .{ .module = shader, .entry_point = "main" },
        };
        const cp = device.createComputePipeline(cp_desc);
        defer cp.release();
        cp.setLabel("cp0");
        _ = cp.label(&buf);
        const cp_bgl = cp.getBindGroupLayout(0);
        cp_bgl.release();
        const cp_async = device.createComputePipelineAsync(cp_desc);
        cp_async.thenFnOwned(Ctx, &ctx, Ctx.onCP, null);
        cp_async.release();

        const qs = device.createQuerySet(.{
            .label = "qs",
            .query_type = .occlusion,
            .count = 4,
        });
        defer qs.release();
        qs.setLabel("qs0");
        _ = qs.label(&buf);
        _ = qs.queryType();
        _ = qs.count();

        const rbe = device.createRenderBundleEncoder(.{
            .label = "rbe",
            .color_formats = &.{.bgra8unorm},
            .depth_stencil_format = .depth24plus,
        });
        defer rbe.release();
        rbe.setLabel("rbe0");
        _ = rbe.label(&buf);
        rbe.setPipeline(rp);
        rbe.setBindGroup(0, bg, &.{0});
        rbe.setVertexBuffer(0, vbuf, 0, null);
        rbe.setIndexBuffer(vbuf, .uint16, 0, null);
        rbe.draw(3, 1, 0, 0);
        rbe.drawIndexed(3, 1, 0, 0, 0);
        rbe.drawIndirect(vbuf, 0);
        rbe.drawIndexedIndirect(vbuf, 0);
        rbe.pushDebugGroup("rb_grp");
        rbe.insertDebugMarker("rb_mark");
        rbe.popDebugGroup();
        const bundle = rbe.finish(.{ .label = "bundle" });
        defer bundle.release();
        bundle.setLabel("b0");
        _ = bundle.label(&buf);

        const enc = device.createCommandEncoder(.{ .label = "enc" });
        defer enc.release();
        enc.setLabel("enc0");
        _ = enc.label(&buf);

        const rpass = enc.beginRenderPass(.{
            .label = "rp_pass",
            .color_attachments = &.{.{
                .view = tview,
                .clear_value = .{ .r = 0.1, .g = 0.2, .b = 0.3, .a = 1.0 },
                .load_op = .clear,
                .store_op = .store,
            }},
            .depth_stencil_attachment = .{
                .view = tview,
                .depth_clear_value = 1.0,
                .depth_load_op = .clear,
                .depth_store_op = .store,
            },
            .occlusion_query_set = qs,
        });
        rpass.setLabel("rpass0");
        _ = rpass.label(&buf);
        rpass.setPipeline(rp);
        rpass.setBindGroup(0, bg, &.{0});
        rpass.setVertexBuffer(0, vbuf, 0, 64);
        rpass.setIndexBuffer(vbuf, .uint32, 0, 64);
        rpass.setViewport(0, 0, 64, 64, 0, 1);
        rpass.setScissorRect(0, 0, 64, 64);
        rpass.setBlendConstant(.{ .r = 1, .g = 1, .b = 1, .a = 1 });
        rpass.setStencilReference(1);
        rpass.beginOcclusionQuery(0);
        rpass.draw(3, 1, 0, 0);
        rpass.drawIndexed(3, 1, 0, 0, 0);
        rpass.drawIndirect(vbuf, 0);
        rpass.drawIndexedIndirect(vbuf, 0);
        rpass.endOcclusionQuery();
        rpass.executeBundles(&.{bundle});
        rpass.pushDebugGroup("rp_grp");
        rpass.insertDebugMarker("rp_mark");
        rpass.popDebugGroup();
        rpass.end();
        rpass.release();

        const cpass = enc.beginComputePass(.{
            .label = "cp_pass",
            .timestamp_writes = .{
                .query_set = qs,
                .beginning_of_pass_write_index = 0,
                .end_of_pass_write_index = 1,
            },
        });
        cpass.setLabel("cpass0");
        _ = cpass.label(&buf);
        cpass.setPipeline(cp);
        cpass.setBindGroup(0, bg, &.{0});
        cpass.dispatchWorkgroups(1, 1, 1);
        cpass.dispatchWorkgroupsIndirect(vbuf, 0);
        cpass.pushDebugGroup("cp_grp");
        cpass.insertDebugMarker("cp_mark");
        cpass.popDebugGroup();
        cpass.end();
        cpass.release();

        enc.copyBufferToBuffer(vbuf, 0, vbuf, 0, 16);
        enc.copyBufferToTexture(
            .{ .buffer = vbuf.handle, .bytes_per_row = 256, .rows_per_image = 1 },
            .{ .texture = tex.handle, .origin = .{}, .aspect = .all },
            .{ .width = 1, .height = 1, .depth_or_array_layers = 1 },
        );
        enc.copyTextureToBuffer(
            .{ .texture = tex.handle },
            .{ .buffer = vbuf.handle, .bytes_per_row = 256 },
            .{ .width = 1, .height = 1 },
        );
        enc.copyTextureToTexture(
            .{ .texture = tex.handle },
            .{ .texture = tex.handle },
            .{ .width = 1, .height = 1 },
        );
        enc.clearBuffer(vbuf, 0, null);
        enc.resolveQuerySet(qs, 0, 2, vbuf, 0);
        enc.pushDebugGroup("enc_grp");
        enc.insertDebugMarker("enc_mark");
        enc.popDebugGroup();

        const cmd = enc.finish(.{ .label = "cmd" });
        defer cmd.release();
        cmd.setLabel("cmd0");
        _ = cmd.label(&buf);

        const data = [_]f32{ 1.0, 2.0, 3.0, 4.0 };
        queue.writeBufferSlice(vbuf, 0, &data);
        queue.writeTexture(
            .{ .texture = tex.handle },
            "abcd",
            .{ .offset = 0, .bytes_per_row = 256, .rows_per_image = 1 },
            .{ .width = 1, .height = 1 },
        );
        queue.copyExternalImageToTexture(
            .{ .source = canvas_el.handle, .origin = .{}, .flip_y = true },
            .{ .texture = tex.handle, .premultiplied_alpha = true },
            .{ .width = 1, .height = 1 },
        );
        queue.submit(&.{cmd});
        const done_p = queue.onSubmittedWorkDone();
        done_p.thenFn(Ctx, &ctx, Ctx.onVoid, null);
        done_p.release();

        qs.destroy();
        tex.destroy();
        vbuf.destroy();
        device.destroy();
    }
    try Mock.assertNoHandleLeaks();
}
