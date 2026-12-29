//! Typed wrappers and global entry points for browser DOM Web APIs.
//! https://developer.mozilla.org/en-US/docs/Web/API/Document_Object_Model

// Imports
const std = @import("std");
const webapi = @import("webapi.zig");

/// Inline or computed `CSSStyleDeclaration` wrapper.
pub const CSSStyleDeclaration = @import("dom/CSSStyleDeclaration.zig");
/// Re-exported 2D `<canvas>` rendering context wrapper.
pub const CanvasRenderingContext2D = webapi.CanvasRenderingContext2D;
/// System `Clipboard` (`navigator.clipboard`) wrapper.
pub const Clipboard = @import("dom/Clipboard.zig");
/// Extracted `DOMRect` geometry struct.
pub const DOMRect = @import("dom/DOMRect.zig");
/// Alias for `DOMRect`.
pub const DOMRectReadOnly = DOMRect;
/// Drag-and-drop / clipboard `DataTransfer` wrapper.
pub const DataTransfer = @import("dom/DataTransfer.zig");
/// DOM `Document` wrapper.
pub const Document = @import("dom/Document.zig");
/// DOM `Element` wrapper.
pub const Element = @import("dom/Element.zig");
/// `Geolocation` (`navigator.geolocation`) wrapper.
pub const Geolocation = @import("dom/Geolocation.zig");
/// `<audio>` element wrapper (alias of `HTMLMediaElement`).
pub const HTMLAudioElement = HTMLMediaElement;
/// `<iframe>` element wrapper.
pub const HTMLIFrameElement = @import("dom/HTMLIFrameElement.zig");
/// `<img>` / `Image` element wrapper.
pub const HTMLImageElement = webapi.Image;
/// Shared `<audio>` / `<video>` `HTMLMediaElement` wrapper.
pub const HTMLMediaElement = @import("dom/HTMLMediaElement.zig");
/// `<video>` element wrapper.
pub const HTMLVideoElement = @import("dom/HTMLVideoElement.zig");
/// Session `History` (`window.history`) wrapper.
pub const History = @import("dom/History.zig");
/// PWA `LaunchParams` wrapper.
pub const LaunchParams = @import("dom/LaunchParams.zig");
/// PWA `LaunchQueue` (`window.launchQueue`) wrapper.
pub const LaunchQueue = @import("dom/LaunchQueue.zig");
/// Document/window `Location` (`window.location`) wrapper.
pub const Location = @import("dom/Location.zig");
/// Re-exported `MediaDevices` (`navigator.mediaDevices`) wrapper.
pub const MediaDevices = webapi.MediaDevices;
/// CSS `MediaQueryList` (`window.matchMedia`) wrapper.
pub const MediaQueryList = @import("dom/MediaQueryList.zig");
/// User-agent `Navigator` (`window.navigator`) wrapper.
pub const Navigator = @import("dom/Navigator.zig");
/// High-resolution `Performance` (`window.performance`) wrapper.
pub const Performance = @import("dom/Performance.zig");
/// Installed `RelatedApplication` entry wrapper.
pub const RelatedApplication = @import("dom/RelatedApplication.zig");
/// `ServiceWorker` instance wrapper.
pub const ServiceWorker = @import("dom/ServiceWorker.zig");
/// `ServiceWorkerContainer` (`navigator.serviceWorker`) wrapper.
pub const ServiceWorkerContainer = @import("dom/ServiceWorkerContainer.zig");
/// `ServiceWorkerRegistration` wrapper.
pub const ServiceWorkerRegistration =
    @import("dom/ServiceWorkerRegistration.zig");
/// Web Share API (`navigator.share`) wrapper.
pub const Share = @import("dom/Share.zig");
/// Alias for `Share.Data`.
pub const ShareData = Share.Data;
/// `DOMTokenList` (`element.classList`) wrapper.
pub const TokenList = @import("dom/TokenList.zig");
/// `VisualViewport` (`window.visualViewport`) wrapper.
pub const VisualViewport = @import("dom/VisualViewport.zig");
/// Browser `Window` wrapper.
pub const Window = @import("dom/Window.zig");

// Shortcuts on imports
const zjb = webapi.zjb;

// Public functions

/// Returns the global Document instance representing the web page.
/// https://developer.mozilla.org/en-US/docs/Web/API/Document
pub fn document() Document {
    return Document.fromHandle(zjb.global("document").asHandle());
}

/// Returns the global Window instance representing the browser window.
/// https://developer.mozilla.org/en-US/docs/Web/API/Window
pub fn window() Window {
    return Window.fromHandle(zjb.global("window").asHandle());
}

/// Returns `event.currentTarget` if non-null, otherwise `event.target`.
pub fn getEventTarget(e: zjb.Handle) zjb.Handle {
    std.debug.assert(!e.isNull());
    std.debug.assert(@backingInt(e) != 0);
    const ct = e.get("currentTarget", zjb.Handle);
    if (!ct.isNull()) return ct;
    ct.release();
    return e.get("target", zjb.Handle);
}

/// Parses HTML/XML/SVG markup into a detached Document via DOMParser.
/// https://developer.mozilla.org/en-US/docs/Web/API/DOMParser/parseFromString
pub fn parseDomString(
    xml_src: []const u8,
    comptime mimetype: []const u8,
) Document {
    std.debug.assert(xml_src.len > 0);
    std.debug.assert(mimetype.len > 0);
    const parser = zjb.global("DOMParser").new(.{});
    defer parser.release();
    const src_h = zjb.string(xml_src);
    defer src_h.release();
    const mime_h = zjb.constString(mimetype);
    const doc = parser.call("parseFromString", .{ src_h, mime_h }, zjb.Handle);
    if (doc.isNull()) {
        doc.release();
        return .null;
    }
    return Document.fromHandle(doc);
}
