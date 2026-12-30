//! Type-safe wrapper for the HTML5 2D canvas rendering context (`CanvasRenderingContext2D`).
//! https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

// Shortcuts on imports
const CanvasRenderingContext2D = @This();
const Element = webapi.dom.Element;
const zjb = webapi.zjb;

// File-level struct members
handle: webapi.Handle,
pub const @"null": CanvasRenderingContext2D = .{ .handle = .null };

// init
/// Acquires a `"2d"` rendering context from a `<canvas>` DOM `Element`.
/// Returns `error.Canvas2DNotSupported` if unavailable.
/// Caller owns the returned handle and must call `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/HTMLCanvasElement/getContext
pub fn fromCanvas(canvas: Element) !CanvasRenderingContext2D {
    std.debug.assert(!canvas.isNull());
    const ctx_h = canvas.handle.call(
        "getContext",
        .{zjb.constString("2d")},
        webapi.Handle,
    );
    if (ctx_h.isNull()) {
        return error.Canvas2DNotSupported;
    }
    return fromHandle(ctx_h);
}

// Public functions
/// Wraps a non-null JS `CanvasRenderingContext2D` handle.
pub fn fromHandle(handle: webapi.Handle) CanvasRenderingContext2D {
    std.debug.assert(!handle.isNull());
    std.debug.assert(@backingInt(handle) != 0);
    return .{ .handle = handle };
}

/// Returns `true` if the underlying JS handle is null or undefined.
pub fn isNull(self: CanvasRenderingContext2D) bool {
    return self.handle.isNull();
}

/// Releases the underlying JS handle.
pub fn release(self: CanvasRenderingContext2D) void {
    self.handle.release();
}

/// Draws `source` (`webapi.Image`, `dom.Element`, or `webapi.Handle`) onto the
/// canvas at destination coordinates `(dx, dy)`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/drawImage
pub fn drawImage(
    self: CanvasRenderingContext2D,
    source: anytype,
    dx: f64,
    dy: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    const src_h = handleOf(source);
    self.handle.call("drawImage", .{ src_h, dx, dy }, void);
}

/// Draws `source` scaled into the destination rectangle `(dx, dy, dw, dh)`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/drawImage
pub fn drawImageScaled(
    self: CanvasRenderingContext2D,
    source: anytype,
    dx: f64,
    dy: f64,
    dw: f64,
    dh: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(dw >= 0.0 and dh >= 0.0);
    const src_h = handleOf(source);
    self.handle.call("drawImage", .{ src_h, dx, dy, dw, dh }, void);
}

/// Draws source sub-rectangle `(sx, sy, sw, sh)` of `source` into
/// destination rectangle `(dx, dy, dw, dh)`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/drawImage
pub fn drawImageRect(
    self: CanvasRenderingContext2D,
    source: anytype,
    sx: f64,
    sy: f64,
    sw: f64,
    sh: f64,
    dx: f64,
    dy: f64,
    dw: f64,
    dh: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(sw >= 0.0 and sh >= 0.0);
    std.debug.assert(dw >= 0.0 and dh >= 0.0);
    const src_h = handleOf(source);
    self.handle.call(
        "drawImage",
        .{ src_h, sx, sy, sw, sh, dx, dy, dw, dh },
        void,
    );
}

/// Clears the pixels in the specified rectangle to transparent black.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/clearRect
pub fn clearRect(
    self: CanvasRenderingContext2D,
    x: f64,
    y: f64,
    w: f64,
    h: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("clearRect", .{ x, y, w, h }, void);
}

/// Draws a filled rectangle at `(x, y)` with dimensions `(w, h)`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/fillRect
pub fn fillRect(
    self: CanvasRenderingContext2D,
    x: f64,
    y: f64,
    w: f64,
    h: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(std.math.isFinite(x) and std.math.isFinite(y));
    std.debug.assert(std.math.isFinite(w) and std.math.isFinite(h));
    self.handle.call("fillRect", .{ x, y, w, h }, void);
}

/// Outlines a rectangle at `(x, y)` with dimensions `(w, h)`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/strokeRect
pub fn strokeRect(
    self: CanvasRenderingContext2D,
    x: f64,
    y: f64,
    w: f64,
    h: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(std.math.isFinite(x) and std.math.isFinite(y));
    std.debug.assert(std.math.isFinite(w) and std.math.isFinite(h));
    self.handle.call("strokeRect", .{ x, y, w, h }, void);
}

/// Starts a new 2D drawing path, emptying the list of sub-paths.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/beginPath
pub fn beginPath(self: CanvasRenderingContext2D) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("beginPath", .{}, void);
}

/// Connects the current sub-path back to its start point.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/closePath
pub fn closePath(self: CanvasRenderingContext2D) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("closePath", .{}, void);
}

/// Begins a new sub-path at `(x, y)`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/moveTo
pub fn moveTo(self: CanvasRenderingContext2D, x: f64, y: f64) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(std.math.isFinite(x) and std.math.isFinite(y));
    self.handle.call("moveTo", .{ x, y }, void);
}

/// Connects the last sub-path point to `(x, y)` with a straight line.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/lineTo
pub fn lineTo(self: CanvasRenderingContext2D, x: f64, y: f64) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(std.math.isFinite(x) and std.math.isFinite(y));
    self.handle.call("lineTo", .{ x, y }, void);
}

/// Strokes the current path using `strokeStyle` and `lineWidth`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/stroke
pub fn stroke(self: CanvasRenderingContext2D) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("stroke", .{}, void);
}

/// Fills the current path using `fillStyle`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/fill
pub fn fill(self: CanvasRenderingContext2D) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("fill", .{}, void);
}

/// Fills the current path using the specified `FillRule`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/fill
pub fn fillWithRule(self: CanvasRenderingContext2D, rule: FillRule) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("fill", .{webapi.constTagName(rule)}, void);
}

/// Adds a circular arc to the current sub-path.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/arc
pub fn arc(
    self: CanvasRenderingContext2D,
    x: f64,
    y: f64,
    radius: f64,
    start_angle: f64,
    end_angle: f64,
    counterclockwise: bool,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(radius >= 0.0);
    self.handle.call(
        "arc",
        .{ x, y, radius, start_angle, end_angle, counterclockwise },
        void,
    );
}

/// Adds a circular arc to the current path using control points and radius.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/arcTo
pub fn arcTo(
    self: CanvasRenderingContext2D,
    x1: f64,
    y1: f64,
    x2: f64,
    y2: f64,
    radius: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(radius >= 0.0);
    self.handle.call("arcTo", .{ x1, y1, x2, y2, radius }, void);
}

/// Adds an elliptical arc to the current sub-path.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/ellipse
pub fn ellipse(
    self: CanvasRenderingContext2D,
    x: f64,
    y: f64,
    radius_x: f64,
    radius_y: f64,
    rotation: f64,
    start_angle: f64,
    end_angle: f64,
    counterclockwise: bool,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(radius_x >= 0.0 and radius_y >= 0.0);
    self.handle.call(
        "ellipse",
        .{
            x,
            y,
            radius_x,
            radius_y,
            rotation,
            start_angle,
            end_angle,
            counterclockwise,
        },
        void,
    );
}

/// Adds a cubic Bezier curve to the current sub-path.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/bezierCurveTo
pub fn bezierCurveTo(
    self: CanvasRenderingContext2D,
    cp1x: f64,
    cp1y: f64,
    cp2x: f64,
    cp2y: f64,
    x: f64,
    y: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("bezierCurveTo", .{ cp1x, cp1y, cp2x, cp2y, x, y }, void);
}

/// Adds a quadratic Bezier curve to the current sub-path.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/quadraticCurveTo
pub fn quadraticCurveTo(
    self: CanvasRenderingContext2D,
    cpx: f64,
    cpy: f64,
    x: f64,
    y: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("quadraticCurveTo", .{ cpx, cpy, x, y }, void);
}

/// Turns the current path into the current clipping region.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/clip
pub fn clip(self: CanvasRenderingContext2D) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("clip", .{}, void);
}

/// Turns the current path into the clipping region using `rule`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/clip
pub fn clipWithRule(self: CanvasRenderingContext2D, rule: FillRule) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("clip", .{webapi.constTagName(rule)}, void);
}

/// Applies a translation transformation by `(x, y)`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/translate
pub fn translate(self: CanvasRenderingContext2D, x: f64, y: f64) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("translate", .{ x, y }, void);
}

/// Rotates the current transform clockwise by `angle` radians.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/rotate
pub fn rotate(self: CanvasRenderingContext2D, angle: f64) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("rotate", .{angle}, void);
}

/// Applies a scaling transformation by `(x, y)`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/scale
pub fn scale(self: CanvasRenderingContext2D, x: f64, y: f64) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("scale", .{ x, y }, void);
}

/// Multiplies the current transformation matrix by `(a, b, c, d, e, f)`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/transform
pub fn transform(
    self: CanvasRenderingContext2D,
    a: f64,
    b: f64,
    c: f64,
    d: f64,
    e: f64,
    f: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("transform", .{ a, b, c, d, e, f }, void);
}

/// Replaces the current transformation matrix with `(a, b, c, d, e, f)`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/setTransform
pub fn setTransform(
    self: CanvasRenderingContext2D,
    a: f64,
    b: f64,
    c: f64,
    d: f64,
    e: f64,
    f: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("setTransform", .{ a, b, c, d, e, f }, void);
}

/// Resets the current transformation matrix to the identity matrix.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/resetTransform
pub fn resetTransform(self: CanvasRenderingContext2D) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.call("resetTransform", .{}, void);
}

/// Creates a linear gradient along the line from `(x0, y0)` to `(x1, y1)`.
/// Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/createLinearGradient
pub fn createLinearGradient(
    self: CanvasRenderingContext2D,
    x0: f64,
    y0: f64,
    x1: f64,
    y1: f64,
) CanvasGradient {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.call(
        "createLinearGradient",
        .{ x0, y0, x1, y1 },
        webapi.Handle,
    );
    return CanvasGradient.fromHandle(h);
}

/// Creates a radial gradient between two circles. Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/createRadialGradient
pub fn createRadialGradient(
    self: CanvasRenderingContext2D,
    x0: f64,
    y0: f64,
    r0: f64,
    x1: f64,
    y1: f64,
    r1: f64,
) CanvasGradient {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(r0 >= 0.0 and r1 >= 0.0);
    const h = self.handle.call(
        "createRadialGradient",
        .{ x0, y0, r0, x1, y1, r1 },
        webapi.Handle,
    );
    return CanvasGradient.fromHandle(h);
}

/// Creates a conic gradient around `(x, y)` starting at `start_angle` radians.
/// Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/createConicGradient
pub fn createConicGradient(
    self: CanvasRenderingContext2D,
    start_angle: f64,
    x: f64,
    y: f64,
) CanvasGradient {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.call(
        "createConicGradient",
        .{ start_angle, x, y },
        webapi.Handle,
    );
    return CanvasGradient.fromHandle(h);
}

/// Creates a repeating pattern from `source` (`Image`, `HTMLCanvasElement`,
/// `OffscreenCanvas`, `ImageBitmap`, or `webapi.Handle`), or `.null` if invalid.
/// Caller must `.release()` when non-null.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/createPattern
pub fn createPattern(
    self: CanvasRenderingContext2D,
    source: anytype,
    repetition: Repetition,
) CanvasPattern {
    std.debug.assert(!self.handle.isNull());
    const src_h = handleOf(source);
    const h = self.handle.call(
        "createPattern",
        .{ src_h, webapi.constTagName(repetition) },
        webapi.Handle,
    );
    if (h.isNull()) {
        h.release();
        return .null;
    }
    return CanvasPattern.fromHandle(h);
}

/// Sets `fillStyle` to a `CanvasGradient`, `CanvasPattern`, or raw handle.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/fillStyle
pub fn setFillStyleHandle(
    self: CanvasRenderingContext2D,
    style: anytype,
) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("fillStyle", handleOf(style));
}

/// Sets `strokeStyle` to a `CanvasGradient`, `CanvasPattern`, or raw handle.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/strokeStyle
pub fn setStrokeStyleHandle(
    self: CanvasRenderingContext2D,
    style: anytype,
) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("strokeStyle", handleOf(style));
}

/// Returns the blur level applied to shadows (`shadowBlur`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/shadowBlur
pub fn shadowBlur(self: CanvasRenderingContext2D) f64 {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("shadowBlur", f64);
}

/// Sets the blur level applied to shadows (`shadowBlur`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/shadowBlur
pub fn setShadowBlur(self: CanvasRenderingContext2D, blur: f64) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(blur >= 0.0);
    self.handle.set("shadowBlur", blur);
}

/// Copies the current `shadowColor` CSS string into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/shadowColor
pub fn shadowColor(self: CanvasRenderingContext2D, buf: []u8) []u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(buf.len > 0);
    const h = self.handle.get("shadowColor", webapi.Handle);
    defer h.release();
    if (h.isNull()) return "";
    return webapi.String.readHandle(h, buf);
}

/// Sets the CSS color used for shadows (`shadowColor`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/shadowColor
pub fn setShadowColor(self: CanvasRenderingContext2D, color: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(color);
    defer s.release();
    self.handle.set("shadowColor", s);
}

/// Returns the horizontal shadow offset (`shadowOffsetX`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/shadowOffsetX
pub fn shadowOffsetX(self: CanvasRenderingContext2D) f64 {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("shadowOffsetX", f64);
}

/// Sets the horizontal shadow offset (`shadowOffsetX`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/shadowOffsetX
pub fn setShadowOffsetX(self: CanvasRenderingContext2D, offset: f64) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("shadowOffsetX", offset);
}

/// Returns the vertical shadow offset (`shadowOffsetY`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/shadowOffsetY
pub fn shadowOffsetY(self: CanvasRenderingContext2D) f64 {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("shadowOffsetY", f64);
}

/// Sets the vertical shadow offset (`shadowOffsetY`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/shadowOffsetY
pub fn setShadowOffsetY(self: CanvasRenderingContext2D, offset: f64) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("shadowOffsetY", offset);
}

/// Returns the global opacity multiplier (`globalAlpha`, 0.0 to 1.0).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/globalAlpha
pub fn globalAlpha(self: CanvasRenderingContext2D) f64 {
    std.debug.assert(!self.handle.isNull());
    return self.handle.get("globalAlpha", f64);
}

/// Sets the global opacity multiplier (`globalAlpha`, 0.0 to 1.0).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/globalAlpha
pub fn setGlobalAlpha(self: CanvasRenderingContext2D, alpha: f64) void {
    std.debug.assert(!self.handle.isNull());
    self.handle.set("globalAlpha", alpha);
}

/// Copies the current `globalCompositeOperation` string into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/globalCompositeOperation
pub fn globalCompositeOperation(
    self: CanvasRenderingContext2D,
    buf: []u8,
) []u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(buf.len > 0);
    const h = self.handle.get("globalCompositeOperation", webapi.Handle);
    defer h.release();
    if (h.isNull()) return "";
    return webapi.String.readHandle(h, buf);
}

/// Sets `globalCompositeOperation` (e.g. `"source-over"`, `"multiply"`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/globalCompositeOperation
pub fn setGlobalCompositeOperation(
    self: CanvasRenderingContext2D,
    op: []const u8,
) void {
    std.debug.assert(!self.handle.isNull());
    const s = zjb.string(op);
    defer s.release();
    self.handle.set("globalCompositeOperation", s);
}

/// Creates a blank `ImageData` object of size `(sw, sh)`.
/// Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/createImageData
pub fn createImageData(
    self: CanvasRenderingContext2D,
    sw: u32,
    sh: u32,
) ImageData {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(sw > 0 and sh > 0);
    const h = self.handle.call(
        "createImageData",
        .{ @as(f64, @floatFromInt(sw)), @as(f64, @floatFromInt(sh)) },
        webapi.Handle,
    );
    return ImageData.fromHandle(h);
}

/// Copies pixel data from rectangle `(sx, sy, sw, sh)` into a new `ImageData`.
/// Caller must `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/getImageData
pub fn getImageData(
    self: CanvasRenderingContext2D,
    sx: f64,
    sy: f64,
    sw: f64,
    sh: f64,
) ImageData {
    std.debug.assert(!self.handle.isNull());
    const h = self.handle.call(
        "getImageData",
        .{ sx, sy, sw, sh },
        webapi.Handle,
    );
    return ImageData.fromHandle(h);
}

/// Paints `image_data` onto the canvas at `(dx, dy)`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/putImageData
pub fn putImageData(
    self: CanvasRenderingContext2D,
    image_data: ImageData,
    dx: f64,
    dy: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!image_data.isNull());
    self.handle.call("putImageData", .{ image_data.handle, dx, dy }, void);
}

/// Paints a dirty sub-rectangle of `image_data` onto the canvas.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/putImageData
pub fn putImageDataDirty(
    self: CanvasRenderingContext2D,
    image_data: ImageData,
    dx: f64,
    dy: f64,
    dirty_x: f64,
    dirty_y: f64,
    dirty_width: f64,
    dirty_height: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(!image_data.isNull());
    self.handle.call(
        "putImageData",
        .{
            image_data.handle,
            dx,
            dy,
            dirty_x,
            dirty_y,
            dirty_width,
            dirty_height,
        },
        void,
    );
}

/// Saves the current drawing state onto the context state stack.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/save
pub fn save(self: CanvasRenderingContext2D) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("save", .{}, void);
}

/// Restores the most recently saved drawing state from the state stack.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/restore
pub fn restore(self: CanvasRenderingContext2D) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.call("restore", .{}, void);
}

/// Sets the CSS color string used to fill shapes and text (`fillStyle`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/fillStyle
pub fn setFillStyle(self: CanvasRenderingContext2D, style: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(style.len > 0);
    const s = zjb.string(style);
    defer s.release();
    self.handle.set("fillStyle", s);
}

/// Sets the CSS color string used to stroke shapes and text (`strokeStyle`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/strokeStyle
pub fn setStrokeStyle(self: CanvasRenderingContext2D, style: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(style.len > 0);
    const s = zjb.string(style);
    defer s.release();
    self.handle.set("strokeStyle", s);
}

/// Sets the stroke thickness in coordinate space units (`lineWidth`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/lineWidth
pub fn setLineWidth(self: CanvasRenderingContext2D, width: f64) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(std.math.isFinite(width) and width > 0.0);
    self.handle.set("lineWidth", width);
}

/// Sets the CSS font specification string used when drawing text (`font`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/font
pub fn setFont(self: CanvasRenderingContext2D, font: []const u8) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(font.len > 0);
    const s = zjb.string(font);
    defer s.release();
    self.handle.set("font", s);
}

/// Copies the current CSS `font` string into `buf`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/font
pub fn getFont(self: CanvasRenderingContext2D, buf: []u8) []u8 {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(buf.len > 0);
    const h = self.handle.get("font", webapi.Handle);
    defer h.release();
    if (h.isNull()) return "";
    return webapi.String.readHandle(h, buf);
}

/// Sets the horizontal alignment used when drawing text (`textAlign`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/textAlign
pub fn setTextAlign(
    self: CanvasRenderingContext2D,
    text_align: TextAlign,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.set("textAlign", webapi.constTagName(text_align));
}

/// Sets the vertical text baseline used when drawing text (`textBaseline`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/textBaseline
pub fn setTextBaseline(
    self: CanvasRenderingContext2D,
    baseline: TextBaseline,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.set("textBaseline", webapi.constTagName(baseline));
}

/// Sets the text direction used when drawing text (`direction`).
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/direction
pub fn setDirection(
    self: CanvasRenderingContext2D,
    dir: TextDirection,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    self.handle.set("direction", webapi.constTagName(dir));
}

/// Draws filled `text` at `(x, y)` using the current font and fill style.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/fillText
pub fn fillText(
    self: CanvasRenderingContext2D,
    text: []const u8,
    x: f64,
    y: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(std.math.isFinite(x) and std.math.isFinite(y));
    const s = zjb.string(text);
    defer s.release();
    self.handle.call("fillText", .{ s, x, y }, void);
}

/// Draws filled `text` at `(x, y)`, scaling horizontally to fit `max_width`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/fillText
pub fn fillTextMaxWidth(
    self: CanvasRenderingContext2D,
    text: []const u8,
    x: f64,
    y: f64,
    max_width: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(std.math.isFinite(x) and std.math.isFinite(y));
    std.debug.assert(std.math.isFinite(max_width) and max_width >= 0.0);
    const s = zjb.string(text);
    defer s.release();
    self.handle.call("fillText", .{ s, x, y, max_width }, void);
}

/// Draws stroked `text` outlines at `(x, y)` using the current stroke style.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/strokeText
pub fn strokeText(
    self: CanvasRenderingContext2D,
    text: []const u8,
    x: f64,
    y: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(std.math.isFinite(x) and std.math.isFinite(y));
    const s = zjb.string(text);
    defer s.release();
    self.handle.call("strokeText", .{ s, x, y }, void);
}

/// Draws stroked `text` at `(x, y)`, scaling horizontally to fit `max_width`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/strokeText
pub fn strokeTextMaxWidth(
    self: CanvasRenderingContext2D,
    text: []const u8,
    x: f64,
    y: f64,
    max_width: f64,
) void {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(std.math.isFinite(x) and std.math.isFinite(y));
    std.debug.assert(std.math.isFinite(max_width) and max_width >= 0.0);
    const s = zjb.string(text);
    defer s.release();
    self.handle.call("strokeText", .{ s, x, y, max_width }, void);
}

/// Measures `text` using the current font and returns a `TextMetrics` wrapper.
/// Caller owns the returned handle and must call `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/measureText
pub fn measureText(
    self: CanvasRenderingContext2D,
    text: []const u8,
) TextMetrics {
    std.debug.assert(!self.handle.isNull());
    std.debug.assert(@backingInt(self.handle) != 0);
    const s = zjb.string(text);
    defer s.release();
    const h = self.handle.call("measureText", .{s}, webapi.Handle);
    return TextMetrics.fromHandle(h);
}

// Extra classes
/// Horizontal alignment values accepted by `CanvasRenderingContext2D.textAlign`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/textAlign
pub const TextAlign = enum {
    left,
    right,
    center,
    start,
    end,
};

/// Winding rule accepted by `fillWithRule` and `clipWithRule`.
pub const FillRule = enum {
    nonzero,
    evenodd,
};

/// Pattern repetition mode accepted by `createPattern`.
pub const Repetition = enum {
    repeat,
    @"repeat-x",
    @"repeat-y",
    @"no-repeat",
};

/// Wrapper around a JavaScript `CanvasGradient` created by
/// `createLinearGradient`, `createRadialGradient`, or `createConicGradient`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasGradient
pub const CanvasGradient = struct {
    handle: webapi.Handle,
    pub const @"null": CanvasGradient = .{ .handle = .null };

    /// Wraps a non-null JS `CanvasGradient` handle.
    pub fn fromHandle(handle: webapi.Handle) CanvasGradient {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: CanvasGradient) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: CanvasGradient) void {
        self.handle.release();
    }

    /// Adds a color stop at `offset` (`0.0` to `1.0`).
    /// https://developer.mozilla.org/en-US/docs/Web/API/CanvasGradient/addColorStop
    pub fn addColorStop(
        self: CanvasGradient,
        offset: f64,
        color: []const u8,
    ) void {
        std.debug.assert(!self.handle.isNull());
        std.debug.assert(offset >= 0.0 and offset <= 1.0);
        const s = zjb.string(color);
        defer s.release();
        self.handle.call("addColorStop", .{ offset, s }, void);
    }
};

/// Wrapper around a JavaScript `CanvasPattern` created by `createPattern`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasPattern
pub const CanvasPattern = struct {
    handle: webapi.Handle,
    pub const @"null": CanvasPattern = .{ .handle = .null };

    /// Wraps a non-null JS `CanvasPattern` handle.
    pub fn fromHandle(handle: webapi.Handle) CanvasPattern {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: CanvasPattern) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: CanvasPattern) void {
        self.handle.release();
    }
};

/// Wrapper around a JavaScript `ImageData` RGBA pixel buffer.
/// https://developer.mozilla.org/en-US/docs/Web/API/ImageData
pub const ImageData = struct {
    handle: webapi.Handle,
    pub const @"null": ImageData = .{ .handle = .null };

    /// Constructs a blank `ImageData` of size `(w, h)`. Caller must
    /// `.release()`.
    /// https://developer.mozilla.org/en-US/docs/Web/API/ImageData/ImageData
    pub fn init(w: u32, h: u32) ImageData {
        std.debug.assert(w > 0 and h > 0);
        const handle = zjb.global("ImageData").new(.{
            @as(f64, @floatFromInt(w)),
            @as(f64, @floatFromInt(h)),
        });
        return ImageData.fromHandle(handle);
    }

    /// Constructs an `ImageData` copying RGBA bytes from `rgba`.
    /// Caller must `.release()`.
    /// https://developer.mozilla.org/en-US/docs/Web/API/ImageData/ImageData
    pub fn fromBytes(w: u32, h: u32, rgba: []const u8) ImageData {
        std.debug.assert(w > 0 and h > 0);
        const clamped = webapi.Uint8ClampedArray.fromSlice(rgba);
        defer clamped.release();
        const handle = zjb.global("ImageData").new(.{
            clamped.handle,
            @as(f64, @floatFromInt(w)),
            @as(f64, @floatFromInt(h)),
        });
        return ImageData.fromHandle(handle);
    }

    /// Wraps a non-null JS `ImageData` handle.
    pub fn fromHandle(handle: webapi.Handle) ImageData {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: ImageData) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: ImageData) void {
        self.handle.release();
    }

    /// Returns the pixel width.
    pub fn width(self: ImageData) u32 {
        std.debug.assert(!self.handle.isNull());
        const raw = self.handle.get("width", i32);
        return if (raw > 0) @intCast(raw) else 0;
    }

    /// Returns the pixel height.
    pub fn height(self: ImageData) u32 {
        std.debug.assert(!self.handle.isNull());
        const raw = self.handle.get("height", i32);
        return if (raw > 0) @intCast(raw) else 0;
    }

    /// Returns the underlying `Uint8ClampedArray` RGBA pixel view.
    /// Caller must `.release()`.
    pub fn data(self: ImageData) webapi.Uint8ClampedArray {
        std.debug.assert(!self.handle.isNull());
        return webapi.Uint8ClampedArray.fromHandle(
            self.handle.get("data", webapi.Handle),
        );
    }
};

/// Vertical baseline values accepted by `CanvasRenderingContext2D.textBaseline`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/textBaseline
pub const TextBaseline = enum {
    top,
    hanging,
    middle,
    alphabetic,
    ideographic,
    bottom,
};

/// Text direction values accepted by `CanvasRenderingContext2D.direction`.
/// https://developer.mozilla.org/en-US/docs/Web/API/CanvasRenderingContext2D/direction
pub const TextDirection = enum {
    ltr,
    rtl,
    inherit,
};

/// Dimensions of a text run returned by `CanvasRenderingContext2D.measureText`.
/// Caller owns the underlying JS handle and must call `.release()`.
/// https://developer.mozilla.org/en-US/docs/Web/API/TextMetrics
pub const TextMetrics = struct {
    handle: webapi.Handle,
    pub const @"null": TextMetrics = .{ .handle = .null };

    /// Wraps a non-null JS `TextMetrics` handle.
    pub fn fromHandle(handle: webapi.Handle) TextMetrics {
        std.debug.assert(!handle.isNull());
        std.debug.assert(@backingInt(handle) != 0);
        return .{ .handle = handle };
    }

    /// Returns `true` if the underlying JS handle is null or undefined.
    pub fn isNull(self: TextMetrics) bool {
        return self.handle.isNull();
    }

    /// Releases the underlying JS handle.
    pub fn release(self: TextMetrics) void {
        self.handle.release();
    }

    /// Returns the advance width of the measured text in CSS pixels.
    pub fn width(self: TextMetrics) f64 {
        std.debug.assert(!self.handle.isNull());
        std.debug.assert(@backingInt(self.handle) != 0);
        return self.handle.get("width", f64);
    }

    /// Distance from the alignment point to the left bounding box edge.
    pub fn actualBoundingBoxLeft(self: TextMetrics) f64 {
        std.debug.assert(!self.handle.isNull());
        std.debug.assert(@backingInt(self.handle) != 0);
        return self.handle.get("actualBoundingBoxLeft", f64);
    }

    /// Distance from the alignment point to the right bounding box edge.
    pub fn actualBoundingBoxRight(self: TextMetrics) f64 {
        std.debug.assert(!self.handle.isNull());
        std.debug.assert(@backingInt(self.handle) != 0);
        return self.handle.get("actualBoundingBoxRight", f64);
    }

    /// Distance from the baseline to the top bounding box edge.
    pub fn actualBoundingBoxAscent(self: TextMetrics) f64 {
        std.debug.assert(!self.handle.isNull());
        std.debug.assert(@backingInt(self.handle) != 0);
        return self.handle.get("actualBoundingBoxAscent", f64);
    }

    /// Distance from the baseline to the bottom bounding box edge.
    pub fn actualBoundingBoxDescent(self: TextMetrics) f64 {
        std.debug.assert(!self.handle.isNull());
        std.debug.assert(@backingInt(self.handle) != 0);
        return self.handle.get("actualBoundingBoxDescent", f64);
    }
};

// Private helper functions
fn handleOf(source: anytype) webapi.Handle {
    const T = @TypeOf(source);
    if (T == webapi.Handle) {
        std.debug.assert(!source.isNull());
        return source;
    }
    if (@hasField(T, "handle")) {
        std.debug.assert(!source.handle.isNull());
        return source.handle;
    }
    @compileError("expected webapi.Handle or wrapper struct with .handle field");
}
