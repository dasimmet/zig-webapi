//! Interactive demo showcasing `HTMLCanvasElement`, extended
//! `CanvasRenderingContext2D` APIs (transforms, arcs/curves, clipping,
//! gradients, patterns, shadows, globalAlpha/composite ops, `ImageData`),
//! `OffscreenCanvas`, `ImageBitmap`, Fullscreen API, and typed form elements
//! (`HTMLFormElement`, `HTMLInputElement`, `FormData`).

// Imports
const std = @import("std");
const webapi = @import("webapi");

// Shortcuts on imports
const Canvas2DDemo = @This();
const dom = webapi.dom;
const Event = webapi.Event;

// File-level struct members
allocator: std.mem.Allocator,
last_blob_url_len: usize = 0,

// Public functions
/// Wires `#canvas2d-demo`, `#canvas2d-form`, export, and fullscreen buttons.
pub fn bind(self: *Canvas2DDemo) void {
    const doc = dom.document();
    if (doc.getElementById("canvas2d-form")) |form_el| {
        defer form_el.release();
        const form = form_el.asForm();
        form.addEventListener("submit", Canvas2DDemo, self, onFormSubmit);
    }
    if (doc.getElementById("btn-canvas2d-export")) |btn| {
        defer btn.release();
        btn.addEventListener("click", Canvas2DDemo, self, onExportClick);
    }
    if (doc.getElementById("btn-canvas2d-fullscreen")) |btn| {
        defer btn.release();
        btn.addEventListener("click", Canvas2DDemo, self, onFullscreenClick);
    }
    self.render();
}

/// Renders the demo scene using transforms, curves, gradients, patterns,
/// shadows, clipping, `ImageData`, `OffscreenCanvas`, and `ImageBitmap`.
pub fn render(self: *Canvas2DDemo) void {
    _ = self;
    const doc = dom.document();
    const canvas_el = doc.getElementById("canvas2d-demo") orelse return;
    defer canvas_el.release();
    const canvas = canvas_el.asCanvas();
    const ctx = canvas.getContext2D() catch return;
    defer ctx.release();

    const w: f64 = @floatFromInt(canvas.width());
    const h: f64 = @floatFromInt(canvas.height());

    // Read form inputs
    var label_buf: [64]u8 = undefined;
    var label: []const u8 = "zig-webapi";
    var use_clip = false;
    var blur: f64 = 12.0;

    if (doc.getElementById("canvas2d-label")) |el| {
        defer el.release();
        const s = el.asInput().value(&label_buf);
        if (s.len > 0) label = s;
    }
    if (doc.getElementById("canvas2d-clip")) |el| {
        defer el.release();
        use_clip = el.asInput().checked();
    }
    if (doc.getElementById("canvas2d-blur")) |el| {
        defer el.release();
        const n = el.asInput().valueAsNumber();
        if (std.math.isFinite(n) and n >= 0.0) blur = n;
    }

    ctx.resetTransform();
    ctx.clearRect(0.0, 0.0, w, h);

    // Linear gradient background
    const bg = ctx.createLinearGradient(0.0, 0.0, w, h);
    defer bg.release();
    bg.addColorStop(0.0, "#102136");
    bg.addColorStop(1.0, "#1f3f5b");
    ctx.setFillStyleHandle(bg);
    ctx.fillRect(0.0, 0.0, w, h);

    // Optional OffscreenCanvas repeating dot pattern
    if (dom.OffscreenCanvas.isSupported()) {
        const tile = dom.OffscreenCanvas.init(16, 16);
        defer tile.release();
        if (tile.getContext2D()) |tctx| {
            defer tctx.release();
            tctx.setFillStyle("rgba(255,255,255,0.08)");
            tctx.beginPath();
            tctx.arc(8.0, 8.0, 2.0, 0.0, webapi.Math.PI * 2.0, false);
            tctx.fill();
            const pat = ctx.createPattern(tile, .repeat);
            defer pat.release();
            if (!pat.isNull()) {
                ctx.setFillStyleHandle(pat);
                ctx.fillRect(0.0, 0.0, w, h);
            }
        } else |_| {}
    }

    // Optional circular clipping region
    ctx.save();
    if (use_clip) {
        ctx.beginPath();
        ctx.arc(w * 0.5, h * 0.5, h * 0.44, 0.0, webapi.Math.PI * 2.0, false);
        ctx.clip();
    }

    // Transform + radial gradient + shadow + arcs/curves
    ctx.save();
    ctx.translate(w * 0.5, h * 0.5);
    ctx.rotate(-0.08);
    ctx.scale(1.05, 1.0);
    ctx.setShadowColor("rgba(0,0,0,0.55)");
    ctx.setShadowBlur(blur);
    ctx.setShadowOffsetX(4.0);
    ctx.setShadowOffsetY(6.0);

    const orb = ctx.createRadialGradient(-20.0, -20.0, 8.0, 0.0, 0.0, 68.0);
    defer orb.release();
    orb.addColorStop(0.0, "#ffd166");
    orb.addColorStop(1.0, "#ef476f");
    ctx.setFillStyleHandle(orb);
    ctx.beginPath();
    ctx.arc(0.0, 0.0, 64.0, 0.0, webapi.Math.PI * 2.0, false);
    ctx.fill();
    ctx.restore();

    // Bezier & quadratic ribbon with globalAlpha & composite op
    ctx.save();
    ctx.setGlobalAlpha(0.75);
    ctx.setGlobalCompositeOperation("screen");
    ctx.setStrokeStyle("#06d6a0");
    ctx.setLineWidth(4.0);
    ctx.beginPath();
    ctx.moveTo(20.0, h * 0.72);
    ctx.bezierCurveTo(w * 0.3, h * 0.2, w * 0.7, h * 0.9, w - 20.0, h * 0.35);
    ctx.stroke();

    ctx.setStrokeStyle("#118ab2");
    ctx.setLineWidth(3.0);
    ctx.beginPath();
    ctx.moveTo(20.0, h * 0.28);
    ctx.quadraticCurveTo(w * 0.5, h * 0.95, w - 20.0, h * 0.25);
    ctx.stroke();
    ctx.restore();

    // ImageData stamp in bottom-left corner
    const patch = ctx.createImageData(24, 24);
    defer patch.release();
    const pixels = patch.data();
    defer pixels.release();
    var y: u32 = 0;
    while (y < 24) : (y += 1) {
        var x: u32 = 0;
        while (x < 24) : (x += 1) {
            const idx: usize = (@as(usize, y) * 24 + @as(usize, x)) * 4;
            pixels.indexSet(idx + 0, @intCast(x * 10));
            pixels.indexSet(idx + 1, @intCast(y * 10));
            pixels.indexSet(idx + 2, 220);
            pixels.indexSet(idx + 3, 255);
        }
    }
    ctx.putImageData(patch, 12.0, h - 36.0);

    // Label text
    ctx.setFillStyle("#ffffff");
    ctx.setFont("bold 22px system-ui, sans-serif");
    ctx.setTextAlign(.center);
    ctx.setTextBaseline(.middle);
    ctx.fillText(label, w * 0.5, h * 0.5);

    ctx.restore();
}

// Private declarations
fn onFormSubmit(self: *Canvas2DDemo, ev: Event.SubmitEvent) void {
    ev.asEvent().preventDefault();
    const doc = dom.document();
    if (doc.getElementById("canvas2d-form")) |form_el| {
        defer form_el.release();
        const fd = form_el.asForm().formData();
        defer fd.release();
        var label_buf: [64]u8 = undefined;
        var blur_buf: [32]u8 = undefined;
        const lbl = fd.getText("label", &label_buf) orelse "";
        const bl = fd.getText("blur", &blur_buf) orelse "0";
        var out_buf: [160]u8 = undefined;
        const msg = std.fmt.bufPrint(
            &out_buf,
            "FormData submitted: label='{s}', blur={s}, clip={}",
            .{ lbl, bl, fd.has("clip") },
        ) catch return;
        doc.setElemText("canvas2d-output", msg);
    }
    self.render();
}

fn onExportClick(self: *Canvas2DDemo, _: Event.PointerEvent) void {
    const doc = dom.document();
    const canvas_el = doc.getElementById("canvas2d-demo") orelse return;
    defer canvas_el.release();
    const canvas = canvas_el.asCanvas();

    var url_writer: std.Io.Writer.Allocating = .init(self.allocator);
    defer url_writer.deinit();
    canvas.toDataURLWriter("image/png", null, &url_writer.writer) catch {};
    self.last_blob_url_len = url_writer.written().len;
    canvas.toBlob(Canvas2DDemo, self, onCanvasBlob, "image/png", null);

    if (dom.ImageBitmap.isSupported()) {
        const bmp_p = dom.ImageBitmap.create(canvas);
        defer bmp_p.release();
        bmp_p.thenFn(Canvas2DDemo, self, onBitmapReady, null);
    }
}

fn onCanvasBlob(self: *Canvas2DDemo, blob: webapi.Blob) void {
    if (blob.isNull()) return;
    var buf: [128]u8 = undefined;
    const msg = std.fmt.bufPrint(
        &buf,
        "Canvas exported: dataURL {d} bytes, Blob {d} bytes",
        .{ self.last_blob_url_len, blob.size() },
    ) catch return;
    dom.document().setElemText("canvas2d-output", msg);
}

fn onBitmapReady(_: *Canvas2DDemo, bmp: dom.ImageBitmap) void {
    defer bmp.close();
    var buf: [96]u8 = undefined;
    const msg = std.fmt.bufPrint(
        &buf,
        "ImageBitmap decoded: {d}x{d}",
        .{ bmp.width(), bmp.height() },
    ) catch return;
    dom.document().setElemText("canvas2d-output", msg);
}

fn onFullscreenClick(_: *Canvas2DDemo, _: Event.PointerEvent) void {
    const doc = dom.document();
    if (!doc.fullscreenEnabled()) {
        doc.setElemText("canvas2d-output", "Fullscreen API not enabled.");
        return;
    }
    if (doc.fullscreenElement()) |fs_el| {
        defer fs_el.release();
        doc.exitFullscreen().release();
    } else if (doc.getElementById("canvas2d-demo")) |canvas_el| {
        defer canvas_el.release();
        canvas_el.requestFullscreen().release();
    }
}
