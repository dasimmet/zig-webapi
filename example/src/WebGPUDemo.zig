//! Interactive WebGPU demo rendering an animated WGSL triangle onto a
//! `<canvas>` and running a WGSL compute shader with async staging-buffer
//! readback when `navigator.gpu` is supported by the browser.

// 1. Imports
const std = @import("std");
const webapi = @import("webapi");

// 2. Shortcuts on imports
const WebGPUDemo = @This();
const dom = webapi.dom;
const Event = webapi.Event;
const WebGPU = webapi.WebGPU;
const zjb = webapi.zjb;

const render_wgsl = @embedFile("shaders/webgpu_render.wgsl");
const compute_wgsl = @embedFile("shaders/webgpu_compute.wgsl");

// 3. File-level struct members
canvas: dom.Element = .null,
canvas_ctx: WebGPU.CanvasContext = .null,
device: WebGPU.Device = .null,
queue: WebGPU.Queue = .null,
render_pipeline: WebGPU.RenderPipeline = .null,
render_bind_group: WebGPU.BindGroup = .null,
vertex_buf: WebGPU.Buffer = .null,
uniform_buf: WebGPU.Buffer = .null,
compute_pipeline: WebGPU.ComputePipeline = .null,
staging_buf: WebGPU.Buffer = .null,
frame_cb: zjb.Handle = .null,
preferred_format: WebGPU.TextureFormat = .bgra8unorm,
ready: bool = false,
animating: bool = false,
compute_pending: bool = false,
start_ms: f64 = 0.0,
adapter_summary: [256]u8 = undefined,
adapter_summary_len: usize = 0,

// 7. Public functions
/// Checks browser WebGPU support, wires UI buttons, and requests a GPU adapter
/// and device when `navigator.gpu` is available.
pub fn bind(self: *WebGPUDemo) void {
    const doc = dom.document();
    if (doc.getElementById("btn-webgpu-toggle")) |btn| {
        defer btn.release();
        btn.addEventListener("click", WebGPUDemo, self, onToggleClick);
    }
    if (doc.getElementById("btn-webgpu-compute")) |btn| {
        defer btn.release();
        btn.addEventListener("click", WebGPUDemo, self, onComputeClick);
    }

    if (!WebGPU.isSupported()) {
        doc.setElemText(
            "webgpu-output",
            "WebGPU is not supported in this browser (navigator.gpu is unavailable).",
        );
        return;
    }

    const canvas = doc.getElementById("webgpu-canvas") orelse {
        doc.setElemText("webgpu-output", "WebGPU canvas element not found.");
        return;
    };
    const canvas_ctx = WebGPU.CanvasContext.fromCanvas(canvas);
    if (canvas_ctx.isNull()) {
        canvas.release();
        doc.setElemText(
            "webgpu-output",
            "Could not acquire a WebGPU canvas context.",
        );
        return;
    }

    const gpu = WebGPU.fromNavigator();
    if (gpu.isNull()) {
        canvas_ctx.release();
        canvas.release();
        doc.setElemText("webgpu-output", "navigator.gpu is unavailable.");
        return;
    }
    defer gpu.release();

    self.canvas = canvas;
    self.canvas_ctx = canvas_ctx;
    self.preferred_format = gpu.getPreferredCanvasFormat() orelse .bgra8unorm;

    doc.setElemText("webgpu-output", "Requesting WebGPU adapter...");
    const p = gpu.requestAdapter(.{ .power_preference = .@"high-performance" });
    defer p.release();
    p.thenFnOwned(WebGPUDemo, self, onAdapter, onError);
}

// 9. Private declarations
fn onAdapter(self: *WebGPUDemo, maybe_adapter: ?WebGPU.Adapter) void {
    const adapter = maybe_adapter orelse {
        dom.document().setElemText(
            "webgpu-output",
            "WebGPU API detected, but no compatible GPU adapter is available.",
        );
        return;
    };
    defer adapter.release();

    const info = adapter.info();
    defer info.release();
    var vendor_buf: [64]u8 = undefined;
    var arch_buf: [64]u8 = undefined;
    var dev_buf: [96]u8 = undefined;
    const vendor = info.vendor(&vendor_buf);
    const arch = info.architecture(&arch_buf);
    const dev = info.device(&dev_buf);

    const lims = adapter.limits();
    defer lims.release();
    const max_tex = lims.maxTextureDimension2D();
    const max_wg = lims.maxComputeWorkgroupSizeX();

    const summary = std.fmt.bufPrint(
        &self.adapter_summary,
        "WebGPU ready | format={s} | vendor={s} arch={s} device={s} | maxTex2D={d} maxWGX={d}",
        .{
            @tagName(self.preferred_format),
            if (vendor.len > 0) vendor else "unknown",
            if (arch.len > 0) arch else "unknown",
            if (dev.len > 0) dev else "default",
            max_tex,
            max_wg,
        },
    ) catch "WebGPU ready.";
    self.adapter_summary_len = summary.len;

    dom.document().setElemText("webgpu-output", "Requesting WebGPU device...");
    const p = adapter.requestDevice(null);
    defer p.release();
    p.thenFnOwned(WebGPUDemo, self, onDevice, onError);
}

fn onDevice(self: *WebGPUDemo, device: WebGPU.Device) void {
    self.device = device;
    self.queue = device.queue();
    device.addEventListener("uncapturederror", WebGPUDemo, self, onUncapturedError);

    self.canvas_ctx.configure(.{
        .device = device,
        .format = self.preferred_format,
        .alpha_mode = .premultiplied,
    });

    self.initRenderPipeline();
    self.initComputePipeline();

    const perf = dom.window().performance();
    defer perf.release();
    self.start_ms = perf.now();

    self.ready = true;
    self.animating = true;
    dom.document().setElemText("btn-webgpu-toggle", "Pause Animation");
    dom.document().setElemText(
        "webgpu-output",
        self.adapter_summary[0..self.adapter_summary_len],
    );

    self.frame_cb = webapi.boundFunction(WebGPUDemo, self, onFrame);
    _ = dom.window().requestAnimationFrame(self.frame_cb);
}

fn initRenderPipeline(self: *WebGPUDemo) void {
    const shader = self.device.createShaderModule(.{
        .label = "webgpu_render_wgsl",
        .code = render_wgsl,
    });
    defer shader.release();

    const vertices = [_]f32{
        0.0,   0.65,  1.0,  0.35, 0.25,
        -0.60, -0.50, 0.20, 0.85, 0.55,
        0.60,  -0.50, 0.25, 0.55, 1.0,
    };
    const vbytes = std.mem.sliceAsBytes(&vertices);
    self.vertex_buf = self.device.createBuffer(.{
        .label = "triangle_vertices",
        .size = vbytes.len,
        .usage = WebGPU.BufferUsage.VERTEX | WebGPU.BufferUsage.COPY_DST,
    });
    self.queue.writeBuffer(self.vertex_buf, 0, vbytes);

    self.uniform_buf = self.device.createBuffer(.{
        .label = "triangle_uniforms",
        .size = 16,
        .usage = WebGPU.BufferUsage.UNIFORM | WebGPU.BufferUsage.COPY_DST,
    });

    const attrs = [_]WebGPU.RenderPipeline.VertexAttribute{
        .{ .format = .float32x2, .offset = 0, .shader_location = 0 },
        .{ .format = .float32x3, .offset = 8, .shader_location = 1 },
    };
    const vb_layouts = [_]?WebGPU.RenderPipeline.VertexBufferLayout{
        .{ .array_stride = 20, .attributes = &attrs },
    };
    const targets = [_]?WebGPU.RenderPipeline.ColorTargetState{
        .{ .format = self.preferred_format },
    };

    self.render_pipeline = self.device.createRenderPipeline(.{
        .label = "triangle_pipeline",
        .layout = .auto,
        .vertex = .{
            .module = shader,
            .entry_point = "vs_main",
            .buffers = &vb_layouts,
        },
        .fragment = .{
            .module = shader,
            .entry_point = "fs_main",
            .targets = &targets,
        },
    });

    const bgl = self.render_pipeline.getBindGroupLayout(0);
    defer bgl.release();
    self.render_bind_group = self.device.createBindGroup(.{
        .layout = bgl,
        .entries = &.{.{
            .binding = 0,
            .resource = .{ .buffer = .{ .buffer = self.uniform_buf } },
        }},
    });
}

fn initComputePipeline(self: *WebGPUDemo) void {
    const shader = self.device.createShaderModule(.{
        .label = "webgpu_compute_wgsl",
        .code = compute_wgsl,
    });
    defer shader.release();

    self.compute_pipeline = self.device.createComputePipeline(.{
        .label = "squares_compute",
        .layout = .auto,
        .compute = .{
            .module = shader,
            .entry_point = "main",
        },
    });
}

fn onFrame(self: *WebGPUDemo, _: zjb.Handle) void {
    if (!self.ready) return;

    const perf = dom.window().performance();
    defer perf.release();
    const elapsed_sec: f32 = @floatCast((perf.now() - self.start_ms) / 1000.0);

    const cw: f32 = @floatFromInt(@max(self.canvas.get("width", i32), 1));
    const ch: f32 = @floatFromInt(@max(self.canvas.get("height", i32), 1));
    const uniforms = [_]f32{ elapsed_sec, cw / ch, 0.0, 0.0 };
    self.queue.writeBufferSlice(self.uniform_buf, 0, &uniforms);

    const tex = self.canvas_ctx.getCurrentTexture();
    if (tex.isNull()) return;
    defer tex.release();

    const view = tex.createView(null);
    defer view.release();

    const encoder = self.device.createCommandEncoder(null);
    defer encoder.release();

    const pass = encoder.beginRenderPass(.{
        .color_attachments = &.{.{
            .view = view,
            .clear_value = .{ .r = 0.05, .g = 0.07, .b = 0.11, .a = 1.0 },
            .load_op = .clear,
            .store_op = .store,
        }},
    });
    pass.setPipeline(self.render_pipeline);
    pass.setBindGroup(0, self.render_bind_group, &.{});
    pass.setVertexBuffer(0, self.vertex_buf, 0, null);
    pass.draw(3, 1, 0, 0);
    pass.end();
    pass.release();

    const cmd = encoder.finish(null);
    defer cmd.release();
    self.queue.submit(&.{cmd});

    if (self.animating) {
        _ = dom.window().requestAnimationFrame(self.frame_cb);
    }
}

fn onToggleClick(self: *WebGPUDemo, _: Event.PointerEvent) void {
    if (!self.ready) return;
    self.animating = !self.animating;
    if (self.animating) {
        dom.document().setElemText("btn-webgpu-toggle", "Pause Animation");
        _ = dom.window().requestAnimationFrame(self.frame_cb);
    } else {
        dom.document().setElemText("btn-webgpu-toggle", "Resume Animation");
    }
}

fn onComputeClick(self: *WebGPUDemo, _: Event.PointerEvent) void {
    if (!self.ready or self.compute_pending) return;

    const byte_len: u64 = 64 * @sizeOf(u32);
    const storage_buf = self.device.createBuffer(.{
        .label = "compute_storage",
        .size = byte_len,
        .usage = WebGPU.BufferUsage.STORAGE | WebGPU.BufferUsage.COPY_SRC,
    });
    defer {
        storage_buf.destroy();
        storage_buf.release();
    }

    const staging_buf = self.device.createBuffer(.{
        .label = "compute_staging",
        .size = byte_len,
        .usage = WebGPU.BufferUsage.MAP_READ | WebGPU.BufferUsage.COPY_DST,
    });

    const bgl = self.compute_pipeline.getBindGroupLayout(0);
    defer bgl.release();
    const bg = self.device.createBindGroup(.{
        .layout = bgl,
        .entries = &.{.{
            .binding = 0,
            .resource = .{ .buffer = .{ .buffer = storage_buf } },
        }},
    });
    defer bg.release();

    const encoder = self.device.createCommandEncoder(null);
    defer encoder.release();

    const pass = encoder.beginComputePass(null);
    pass.setPipeline(self.compute_pipeline);
    pass.setBindGroup(0, bg, &.{});
    pass.dispatchWorkgroups(1, 1, 1);
    pass.end();
    pass.release();

    encoder.copyBufferToBuffer(storage_buf, 0, staging_buf, 0, byte_len);

    const cmd = encoder.finish(null);
    defer cmd.release();
    self.queue.submit(&.{cmd});

    self.staging_buf = staging_buf;
    self.compute_pending = true;
    const mp = staging_buf.mapAsync(WebGPU.MapMode.READ, null, null);
    defer mp.release();
    mp.thenFn(WebGPUDemo, self, onComputeMapped, onError);
}

fn onComputeMapped(self: *WebGPUDemo) void {
    self.compute_pending = false;
    if (self.staging_buf.isNull()) return;
    defer {
        self.staging_buf.unmap();
        self.staging_buf.destroy();
        self.staging_buf.release();
        self.staging_buf = .null;
    }

    var results: [64]u32 = @splat(0);
    self.staging_buf.readMappedRange(0, std.mem.sliceAsBytes(&results));

    var out_buf: [512]u8 = undefined;
    const msg = std.fmt.bufPrint(
        &out_buf,
        "{s}\nCompute shader output (i+1)^2: [{d}, {d}, {d}, {d}, {d}, {d}, {d}, {d}, ...]",
        .{
            self.adapter_summary[0..self.adapter_summary_len],
            results[0],
            results[1],
            results[2],
            results[3],
            results[4],
            results[5],
            results[6],
            results[7],
        },
    ) catch return;
    dom.document().setElemText("webgpu-output", msg);
}

fn onUncapturedError(_: *WebGPUDemo, ev: Event.GPUUncapturedErrorEvent) void {
    const gpu_err = ev.gpuError();
    if (gpu_err.isNull()) return;
    defer gpu_err.release();

    var msg_buf: [256]u8 = undefined;
    const err_msg = gpu_err.message(&msg_buf);
    var out_buf: [320]u8 = undefined;
    const full = std.fmt.bufPrint(
        &out_buf,
        "WebGPU uncaptured error: {s}",
        .{err_msg},
    ) catch return;
    dom.document().setElemText("webgpu-output", full);
}

fn onError(self: *WebGPUDemo, err_h: zjb.Handle) void {
    self.compute_pending = false;
    if (!self.staging_buf.isNull()) {
        self.staging_buf.destroy();
        self.staging_buf.release();
        self.staging_buf = .null;
    }
    var buf: [256]u8 = undefined;
    const msg_h = err_h.get("message", zjb.Handle);
    defer msg_h.release();
    const err_msg = if (!msg_h.isNull())
        webapi.String.readHandle(msg_h, &buf)
    else
        "WebGPU operation failed.";
    var out_buf: [320]u8 = undefined;
    const full = std.fmt.bufPrint(
        &out_buf,
        "WebGPU error: {s}",
        .{err_msg},
    ) catch return;
    dom.document().setElemText("webgpu-output", full);
}
