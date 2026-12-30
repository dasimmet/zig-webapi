# webapi

`webapi` is a Zig library for **type-safe handle-based access to JavaScript from Zig WebAssembly cores**, built around a modified version of [`zig-javascript-bridge`](https://github.com/scottredig/zig-javascript-bridge) (`zjb`).

Because WebAssembly linear memory cannot directly hold references to JavaScript objects, JavaScript values (DOM nodes, events, promises, typed arrays, WebGL resources, and callbacks) live in JS-side handle tables (`_handles` for dynamic positive-ID `webapi.Handle` values and `_consthandles` for memoized negative-ID `zjb.ConstHandle` values). Your Zig WebAssembly core passes those integer handles across the WASM boundary through generated `zjb` bindings and interacts with them via zero-overhead Zig wrapper structs, releasing dynamic handles with `.release()` when done.

- **Landing Page**: <https://dasimmet.github.io/zig-webapi/>
- **API Documentation**: <https://dasimmet.github.io/zig-webapi/docs/>
- **Live Example**: <https://dasimmet.github.io/zig-webapi/example/>

On top of handle-based JS interop, `webapi` lets Zig WebAssembly applications use DOM APIs, events, WebGL, WebGPU, Fetch, Promises, IndexedDB, WebRTC, WebSockets, WebDAV, BroadcastChannel, WebAssembly/JSPI, and a pure-Zig WASI Snapshot Preview 1 runtime without writing custom JavaScript glue or relying on global callback singletons.

## Requirements

- **Zig**: `0.17.1` (see `minimum_zig_version` in [`build.zig.zon`](build.zig.zon))
- **Targets**: `wasm32-freestanding` or `wasm64-freestanding` in the browser; host target (`b.graph.host`) for unit tests via the built-in in-memory `zjb` mock.
 
## Modules

All modules are re-exported from [`src/webapi.zig`](src/webapi.zig):

| Module / Symbol                                                       | Purpose                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| --------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`webapi`](src/webapi.zig) (root)                                     | Context-bound callbacks (`boundFunction`, `boundFunctionOwned`, `boundEventListener*`, `boundEventListener*Handle`, `removeEventListener`), Web Crypto PRNG (`pseudoRandomNumberGenerator`), `constTagName`, `getUri`, `atob`, `btoa`.                                                                                                                                                                                                                                                                                                                                                                     |
| [`webapi.zjb`](src/webapi.zig)                                        | Resolves to `@import("zjb")` on WASM targets and [`src/testing/zjb.zig`](src/testing/zjb.zig) on host targets.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| [`webapi.Array`](src/Array.zig)                                       | JavaScript `Array` wrapper (`init`, `fromStrings`, `isArray`, `len`, `push`, `pushString`, `get`, `toStringsAlloc`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| [`webapi.Blob`](src/Blob.zig)                                         | Binary large object (`Blob`) wrapper (`fromBytes`, `fromText`, `slice`, `text`, `arrayBuffer`, `bytes`, `stream`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| [`webapi.URL`](src/URL.zig)                                           | `URL` and `URLSearchParams` wrappers (`init`, `tryInit`, `parse`, `canParse`, `createObjectURL`, `revokeObjectURL`, component getters/setters).                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| [`webapi.codec`](src/codec.zig)                                       | Cached singleton JS `TextEncoder` / `TextDecoder` helpers (`encode`, `decode`, `decodeWithEncoding`, `decodeWithEncodingAlloc`) and reusable `TextDecoder` wrapper (`initUtf8`, `tryInit`, `decode`, `decodeBytesAlloc`).                                                                                                                                                                                                                                                                                                                                                                                       |
| [`webapi.CompressionStream`](src/CompressionStream.zig)               | Compression Streams API `CompressionStream` (`init`, `tryInit`, `compress`, `compressHandle` for `brotli`, `gzip`, `deflate`, `deflate-raw`, `zstd`).                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| [`webapi.console`](src/console.zig)                                   | Browser console logging (`log`, `debug`, `@"error"`) and `rootLogFn` for `std.Options.logFn`.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| [`webapi.Crypto`](src/Crypto.zig)                                     | Web Crypto API (`Crypto.global()`, `getRandomValues`, `random`, `stdRandom`, `randomUUID`, `SubtleCrypto`, `CryptoKey`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| [`webapi.Date`](src/Date.zig)                                         | JavaScript `Date` built-in wrapper (`init`, `initFromTimestamp`, `initFromString`, `initFromParts`, `now`, `parse`, `utc`, component getters/setters, ISO/locale formatting).                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| [`webapi.DecompressionStream`](src/DecompressionStream.zig)           | Compression Streams API `DecompressionStream` (`init`, `tryInit`, `decompress`, `decompressHandle`), `ReadableStream`, `WritableStream`, and `WritableStreamDefaultWriter`.                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| [`webapi.dom`](src/dom.zig)                                           | Typed DOM wrappers: `Document` (incl. `createElementNS`, Fullscreen API, `removeEventListener`), `DOMParser`, `Window` (incl. `screen`, `atob`/`btoa`, `removeEventListener`), `Element` (incl. `requestFullscreen`, `asForm`/`asInput`/`asCanvas`, `removeEventListener`), `FormData`, `HTMLFormElement`, `HTMLInputElement`, `HTMLCanvasElement`, `OffscreenCanvas`, `ImageBitmap`, `Screen`, `StorageManager`, `LockManager`, `CSSStyleDeclaration`, `TokenList`, `DOMRect`, `Location`, `History`, `Navigator`, `Clipboard`, `Geolocation`, `Share`, `Performance`, `MediaQueryList`, `VisualViewport`, `DataTransfer`, `HTMLIFrameElement`, `HTMLMediaElement`, `HTMLAudioElement`, `HTMLVideoElement`, `LaunchQueue`, `LaunchParams`, `RelatedApplication`, `ServiceWorker`, `ServiceWorkerContainer`, `ServiceWorkerRegistration`. |
| [`webapi.Event`](src/Event.zig)                                       | Base `Event` wrapper and compile-time `EventFor(name)` mapping to `KeyboardEvent`, `PointerEvent`, `MouseEvent`, `WheelEvent`, `InputEvent` (incl. `dataWriter`), `DragEvent`, `ClipboardEvent`, `FocusEvent`, `SubmitEvent`, `TouchEvent`, `HashChangeEvent`, `PopStateEvent`, `MediaQueryListEvent`, `MediaStreamTrackEvent`, `BeforeInstallPromptEvent`, `MessageEvent`, `ErrorEvent`, `CloseEvent`, `RTCDataChannelEvent`, `RTCPeerConnectionIceEvent`, and `RTCPeerConnectionIceErrorEvent`.                                                                                                               |
| [`webapi.File`](src/File.zig)                                         | `File`, `File.List`, and `File.Iterator` wrappers (`fromBytes`, `fromText`, `fromBlob`, `name`, `size`, `mimeType`, `lastModified`, `webkitRelativePath`, `iterate`).                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| [`webapi.js`](src/js.zig)                                             | Core ECMAScript coercion (`toBool`, `boolHandle`, `toNumber`), cross-runtime timers (`setTimeout`, `clearTimeout`, `setTimeoutHandle`, `clearTimeoutHandle`, `setInterval`, `clearInterval`), Base64 (`atob`, `btoa`, `*Alloc`, `*Writer`), and exception-safe calls (`tryCall`, `tryConstruct`, `TryResult`, `registerTryCall`, `registerTryConstruct`, `clearHelpers`).                                                                                                                                                                                                                                   |
| [`webapi.JSON`](src/JSON.zig)                                         | ECMAScript `JSON` namespace (`parse`, `tryParse`, `stringify`, `stringifyAlloc`, `stringifyWriter`, `stringifyPretty*`, `tryStringifyHandle`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| [`webapi.Map`](src/Map.zig)                                           | JavaScript `Map` wrapper (`init`, `fromIterable`, `size`, `get`, `set`, `has`, `delete`, `clear`, `keys`, `values`, `entries`, `forEach`, `forEachOwned`).                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| [`webapi.Math`](src/Math.zig)                                         | Stateless ECMAScript `Math` constants and functions (`abs`, `acos`, `asin`, `atan`, `atan2`, `cbrt`, `ceil`, `clz32`, `cos`, `exp`, `floor`, `hypot`, `imul`, `log*`, `max`, `min`, `pow`, `random`, `round`, `sign`, `sin`, `sqrt`, `tan`, `trunc`).                                                                                                                                                                                                                                                                                                                                                           |
| [`webapi.MediaStream`](src/MediaStream.zig)                           | Audio & video input capture (`MediaStream`, `MediaDevices.getUserMedia`, `MediaDevices.getDisplayMedia`, `MediaDevices.enumerateDevices`, `MediaStreamTrack`, `MediaDeviceInfo`).                                                                                                                                                                                                                                                                                                                                                                                                                               |
| [`webapi.Object`](src/Object.zig)                                     | Plain JavaScript `Object` wrapper (`init`, `get`, `set`, `setString`, `setConstString`, `getStringAlloc`, `hasOwn`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| [`webapi.Promise`](src/Promise.zig)                                   | `Promise` and `Promise.Typed(T)` wrappers with `resolve`, `all`, `any`, and context-bound `.thenFn(...)` / `.thenFnOwned(...)`.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| [`webapi.Proxy`](src/Proxy.zig)                                       | JavaScript `Proxy` and `Proxy.revocable` wrappers (`init`, `initHandle`, `revocable`, `revocableHandle`, `Handler`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| [`webapi.RegExp`](src/RegExp.zig)                                     | `RegExp` and `RegExp.Match` wrappers (`init`, `initPattern`, `tryInit`, `tryInitPattern`, `escape`, flag getters, `lastIndex`, `testStr`, `exec`, `match`, `search`, `split`, `replace`, `replaceAll`).                                                                                                                                                                                                                                                                                                                                                                                                         |
| [`webapi.Set`](src/Set.zig)                                           | JavaScript `Set` wrapper (`init`, `fromIterable`, `size`, `add`, `has`, `delete`, `clear`, `values`, `entries`, `forEach`, `forEachOwned`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| [`webapi.String`](src/String.zig)                                     | `String` wrapper (`init`, `length`, `encode`, `decode`, `read`, `readAlloc`, `readWriter`) and UTF-8 handle extraction (`readHandle`, `readHandleAlloc`, `readHandleWriter`, `readHandles`).                                                                                                                                                                                                                                                                                                                                                                                                                    |
| [`webapi.TypedArray`](src/TypedArray.zig)                             | Generic `TypedArray(Elem, js_name)` and root re-exports `Int8Array`, `Uint8ClampedArray`, `Int16Array`, `Uint16Array`, `Int32Array`, `Uint32Array`, `Float32Array`, `Float64Array`, `BigInt64Array`, `BigUint64Array`.                                                                                                                                                                                                                                                                                                                                                                                          |
| [`webapi.Uint8Array`](src/Uint8Array.zig)                             | `Uint8Array` wrapper (`init`, `len`, `byteLength`, `byteOffset`, `fromBytes`, `viewOf`, `fromArrayBuffer*`, `subarray`, `slice`, `setBytes`, `copyTo`) and `ArrayBuffer` byte-transfer helpers.                                                                                                                                                                                                                                                                                                                                                                                                                 |
| [`webapi.Fetch`](src/Fetch.zig) / [`webapi.fetch`](src/Fetch.zig)     | Browser Fetch API: `fetch`, `Headers`, `RequestInit`, and `Response`.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| [`webapi.WebDAV`](src/WebDAV.zig)                                     | Generic WebDAV (RFC 4918) client utilities: path/URL helpers, `PROPFIND` XML parsing, and async Fetch operations (`propfind`, `getFile`, `putFile`, `deleteItem`, `mkcol`).                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| [`webapi.download`](src/download.zig)                                 | Trigger browser file downloads from raw byte slices (`download.bytes`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| [`webapi.WebGL`](src/WebGL.zig)                                       | WebGL2 / WebGL rendering context, buffers, textures, shaders/programs (`createProgramFromSource`), uniforms (`uploadMat4`, etc.), framebuffers, VAOs, and draw calls.                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| [`webapi.WebGPU`](src/WebGPU.zig)                                     | WebGPU API (`navigator.gpu`): `Adapter`, `Device`, `Queue`, `CanvasContext`, `Buffer`, `Texture`, `Sampler`, `ShaderModule`, `BindGroupLayout`, `BindGroup`, `PipelineLayout`, `RenderPipeline`, `ComputePipeline`, `CommandEncoder`, `RenderPassEncoder`, `ComputePassEncoder`, `RenderBundleEncoder`, and `QuerySet`.                                                                                                                                                                                                                                                                                         |
| [`webapi.Image`](src/Image.zig)                                       | `Image` (`HTMLImageElement`) wrapper (`init`, `initWithSize`, `setSrc`, `naturalWidth`, `naturalHeight`, `decode`, `addEventListener`, `addEventListenerOwned`).                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| [`webapi.CanvasRenderingContext2D`](src/CanvasRenderingContext2D.zig) | 2D canvas rendering context wrapper (`fromCanvas`, transforms, arcs/curves, clipping, `CanvasGradient`, `CanvasPattern`, shadows, `globalAlpha`/`globalCompositeOperation`, `ImageData`, `drawImage*`, rects, paths, text rendering, `measureText`).                                                                                                                                                                                                                                                                                                                                                          |
| [`webapi.IndexedDb`](src/IndexedDb.zig)                               | Context-bound async `IndexedDB` wrapper (`open`, `Database`, `Transaction`, `ObjectStore`, `loadAllEntries`) using detached `Uint8Array` copies safe across WASM memory growth.                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| [`webapi.WebRTC`](src/WebRTC.zig)                                     | `RTCPeerConnection`, `RTCDataChannel`, `RTCSessionDescription`, `RTCIceCandidate`, `RTCConfiguration` (`toHandle`, `stringify*`), and `RTCIceServer`.                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| [`webapi.WebSocket`](src/WebSocket.zig)                               | `WebSocket` wrapper (`init*`, `tryInit`, `tryInitWithOptions`, `ReadyState`, `addEventListener`, `addEventListenerOwned`).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| [`webapi.BroadcastChannel`](src/BroadcastChannel.zig)                 | Cross-tab / worker `BroadcastChannel` wrapper.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |
| [`webapi.Worker`](src/Worker.zig)                                     | Web Workers API: `Worker`, `SharedWorker`, `MessagePort`, `MessageChannel`, `DedicatedWorkerGlobalScope`, `SharedWorkerGlobalScope`, `WorkerNavigator`, `WorkerLocation`.                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| [`webapi.WebAssembly`](src/WebAssembly.zig)                           | `Module`, `Instance`, `Memory`, `validate`, `compile`, `compileStreaming`, `instantiate`, `instantiateAsync`, `instantiateStreaming`, and JSPI (`Suspending`, `isJspiSupported`, `promising`).                                                                                                                                                                                                                                                                                                                                                                                                                  |
| [`webapi.WebAudio`](src/WebAudio.zig)                                 | Web Audio API: `AudioContext`, `AudioBuffer`, `AudioBufferSourceNode`, `MediaStreamAudioSourceNode`, `AnalyserNode`, `AudioDestinationNode`, and `ContextState` for decoding, playing, and analysing live or buffered audio.                                                                                                                                                                                                                                                                                                                                                                                    |
| [`webapi.Wasi`](src/Wasi.zig)                                         | Pure-Zig WASI Snapshot Preview 1 runtime for running WASM binaries in the browser with in-memory, `.tar`, and `IndexedDb`-backed filesystems ([`src/Wasi/FileSystem.zig`](src/Wasi/FileSystem.zig)).                                                                                                                                                                                                                                                                                                                                                                                                            |
| [`webapi.testing`](src/testing.zig)                                   | Host-side unit tests and handle-leak checks powered by [`src/testing/zjb.zig`](src/testing/zjb.zig).                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |

## Quick Start

### 1. Add `webapi` to `build.zig.zon`

Fetch `webapi` with `zig fetch`:

```bash
zig fetch --save=webapi git+https://github.com/dasimmet/zig-webapi
```

Or add it directly to `build.zig.zon` (for local checkouts, use `.path = "../zig-webapi"` instead of `.url`/`.hash`):

```zig
.{
    .name = .my_wasm_app,
    .version = "0.0.1",
    .minimum_zig_version = "0.17.1",
    .fingerprint = 0x...,
    .dependencies = .{
        .webapi = .{
            .url = "git+https://github.com/dasimmet/zig-webapi#f9fd8468a3031a25985eefdf10b9f922e8138835",
            .hash = "webapi-0.0.1-fgeJxBcHBwBJNu2Zqi32OMNc8lfee1cW0wNFgs1PoOFx",
        },
    },
    .paths = .{ "build.zig", "build.zig.zon", "src", "static" },
}
```

### 2. Configure `build.zig`

`webapi` exports both the `"webapi"` Zig module (with `"zjb"` already wired in) and a `bindgen` helper that generates the matching JavaScript `Zjb` class from your compiled `.wasm` binary:

```zig
const std = @import("std");
const webapi_pkg = @import("webapi");

pub fn build(b: *std.Build) void {
    const optimize = b.standardOptimizeOption(.{});
    const wasm_target = b.standardTargetOptions(.{
        .default_target = .{
            .cpu_arch = .wasm32,
            .os_tag = .freestanding,
        },
    });

    const webapi_mod = b.dependency("webapi", .{}).module("webapi");

    const exe = b.addExecutable(.{
        .name = "app",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = wasm_target,
            .optimize = optimize,
            .strip = false,
            .imports = &.{
                .{ .name = "webapi", .module = webapi_mod },
            },
        }),
    });
    exe.rdynamic = true;

    const zjb_bindings = webapi_pkg.bindgen(b, .{
        .wasm = exe.getEmittedBin(),
        .basename = "zjb_bindings.js",
        .classname = "Zjb",
        .module_style = .es6,
        .minify = optimize != .debug,
    });

    b.default_step.dependOn(&b.addInstallFile(exe.getEmittedBin(), "www/app.wasm").step);
    b.default_step.dependOn(&b.addInstallFile(zjb_bindings, "www/zjb_bindings.js").step);
}
```

### 3. Write Zig Application Code

```zig
const std = @import("std");
const webapi = @import("webapi");

const dom = webapi.dom;
const Event = webapi.Event;

pub const std_options: std.Options = .{
    .logFn = webapi.console.rootLogFn,
    .log_level = .debug,
};

pub const panic = webapi.panic;

const App = struct {
    clicks: u32 = 0,

    fn onClick(self: *App, ev: Event.PointerEvent) void {
        _ = ev;
        self.clicks += 1;
        var buf: [64]u8 = undefined;
        const msg = std.fmt.bufPrint(&buf, "Clicked {d} times", .{self.clicks}) catch return;
        dom.document().setElemText("status", msg);
    }
};

pub fn main(init: std.process.Init.Minimal) !void {
    _ = init;
    const app = try std.heap.wasm_allocator.create(App);
    app.* = .{};

    if (dom.document().getElementById("my-btn")) |btn| {
        defer btn.release();
        btn.addEventListener("click", App, app, App.onClick);
    }

    std.log.info("App ready", .{});
}
```

### 4. Bootstrap in JavaScript

```javascript
import { Zjb } from "./zjb_bindings.js";

const zjb = new Zjb();
const { instance } = await WebAssembly.instantiateStreaming(fetch("app.wasm"), {
  env: {
    memory: new WebAssembly.Memory({ initial: 16 }),
    __stack_pointer: 0,
  },
  zjb: zjb.imports,
});

zjb.setInstance(instance);
instance.exports._start();
```

## Handle Ownership Rules

`webapi.Handle` values are positive integer IDs referencing dynamic JavaScript objects stored in `Zjb._handles`, while `zjb.ConstHandle` values are negative integer IDs referencing memoized objects/strings in `Zjb._consthandles`:

- **Release owned handles**: Any wrapper or `webapi.Handle` returned by constructors or getters (`getElementById`, `getUniformLocation`, `createBuffer`, `fetch`, `response.text()`, `event.target()`, etc.) must be released with `.release()` when no longer needed.
- **Bound callback handles**: `boundFunction` and `boundFunctionOwned` memoize the per-function trampoline as a `zjb.ConstHandle` and bind the runtime context pointer into a returned `webapi.Handle` that must be released with `.release()` when no longer needed. Higher-level helpers (`addEventListener*`, `Promise.thenFn` / `thenFnOwned`, `Window.setTimeout`/`setInterval`, `LaunchQueue.setConsumer*`) release their intermediate bound handle automatically.
- **Callback & listener views**: Handles passed into `boundFunction`, `addEventListener`, and `Promise.thenFn` callbacks are non-owning views and are automatically released when the callback returns. Use `~Owned` variants (`boundFunctionOwned`, `addEventListenerOwned`, `boundEventListenerOwned`, `boundEventListenerTypedOwned`, `Promise.thenFnOwned`, etc.) if you need to keep the handle past callback return.
- **Global singletons**: `dom.document()`, `dom.window()`, and `Crypto.global()` wrap `zjb.ConstHandle` values and do not need to be released.

## Naming Conventions

### Casing

- **Types, wrapper modules, and `type`-returning functions** use `PascalCase` (preserving Web IDL acronyms): `Element`, `Uint8Array`, `RegExp`, `URL`, `DOMRect`, `HTMLVideoElement`, `WebGPU`, `Event.EventFor(name)`, `Promise.Typed(T)`, `IndexedDb.OpenOptions(Ctx)`.
- **Stateless namespace modules and value-returning functions/methods** use `camelCase`: `dom`, `codec`, `console`, `download`, `js`, `testing`, `pseudoRandomNumberGenerator()`, `getElementById()`, `readHandleAlloc()`.
- **Struct fields, variables, and parameters** use `snake_case` (`delay_ms`, `byte_offset`). Enum tags serialized directly to JavaScript via `constTagName` match their Web IDL string spelling (e.g. `.@"deflate-raw"`, `.@"same-origin"`), and WebGL/WebGPU bitmasks/constants match their spec `SCREAMING_SNAKE_CASE` names (`WebGL.ARRAY_BUFFER`, `WebGPU.BufferUsage.STORAGE`).

### Handle Wrapper Lifecycle (`fromHandle`, `isNull`, `release`, `toHandle`)

- Every handle-backed struct exposes `handle: webapi.Handle`, a null sentinel `pub const @"null": Self = .{ .handle = .null }`, `fromHandle(handle: webapi.Handle) Self` (asserting non-null), `isNull(self: Self) bool`, and `release(self: Self) void` (taking `self` by value).
- **Constructors (`init*`, `from*`)**: `init`, `initWith*`, `initFrom*`, `fromBytes`, `fromText`, `fromBlob`, `fromTracks`, `fromCanvas`, and `fromNavigator` return owned handles that must be released with `.release()`.
- **Borrowed upcast/reinterpretation views (`as*`, `fromEvent`, `fromElement`)**: `asEvent()`, `asElement()`, `asBlob()`, `asMedia()`, `asVideo()`, `asIFrame()`, `fromEvent()`, and `fromElement()` wrap the same underlying `webapi.Handle` without duplicating ownership—release only the owning wrapper.
- **Options & descriptor serialization (`toHandle`)**: Pure-Zig options and descriptor structs (`Fetch.RequestInit`, `Blob.Options`, `File.Options`, `Worker.Options`, `Geolocation.Options`, `Share.Data`, `Element.ScrollIntoViewOptions`, `WebRTC.RTCConfiguration`, `MediaDevices.*Constraints`, `WebGPU.*Descriptor`) expose `toHandle(self) webapi.Handle` returning a newly created JS object handle that the caller must `.release()`.

### Borrowed Callbacks vs. `~Owned` Functions

By default, callbacks invoked from JavaScript pass **borrowed** handle/wrapper arguments and automatically release them as soon as the Zig callback returns:

- **Default (auto-released on return)**: `boundFunction`, `boundEventListener`, `boundEventListenerTyped`, `addEventListener`, `addChangeListener`, `Promise.thenFn`, `Promise.Typed(T).thenFn`, `LaunchQueue.setConsumer`, `DataTransfer.Item.getAsString`, `Geolocation.getCurrentPosition` / `watchPosition`, `RTCPeerConnection.createOffer` / `createAnswer` / `setLocalDescription` / `setRemoteDescription`.
- **`~Owned` suffix (callback owns the handle)**: `boundFunctionOwned`, `boundEventListenerOwned`, `boundEventListenerTypedOwned`, `addEventListenerOwned`, `addChangeListenerOwned`, `Promise.thenFnOwned`, `Promise.Typed(T).thenFnOwned`, `LaunchQueue.setConsumerOwned`, `DataTransfer.Item.getAsStringOwned`, `Geolocation.getCurrentPositionOwned` / `watchPositionOwned`, and `RTCPeerConnection.createOfferOwned` / `createAnswerOwned` / `setLocalDescriptionOwned` / `setRemoteDescriptionOwned` transfer ownership of the callback's handle/wrapper argument(s) to the Zig callback so they can be stored past callback return; the callback must call `.release()` when finished.

### `try~` Functions (JS Exception Catching) vs. `!T` Zig Error Unions

Direct `zjb` calls and `init*` constructors invoke JavaScript without a `try { ... } catch` wrapper, so a thrown JavaScript exception (`SyntaxError`, `TypeError`, `DOMException`) unwinds out of the WASM call:

- **`try~` prefix (catches JavaScript exceptions)**: Functions prefixed with `try` catch JS exceptions on the host side and return an optional (`?T`, returning `null` on exception) or `js.TryResult` (inspected via `.ok()`, `.value()`, and `.errorAlloc(allocator)`):
  - `js.tryCall(fn_handle, this_arg, args) -> js.TryResult`
  - `js.tryConstruct(ctor, args) -> ?webapi.Handle`
  - `RegExp.tryInit(pattern, flags) -> ?RegExp` & `RegExp.tryInitPattern(pattern) -> ?RegExp`
  - `codec.TextDecoder.tryInit(encoding) -> ?codec.TextDecoder`
  - `URL.tryInit(url, base) -> ?URL`
  - `WebSocket.tryInit(ws_url) -> ?WebSocket` & `WebSocket.tryInitWithOptions(ws_url, options) -> ?WebSocket`
  - `CompressionStream.tryInit(format) -> ?CompressionStream` & `DecompressionStream.tryInit(format) -> ?DecompressionStream`
  - Under strict Content Security Policies without `'unsafe-eval'`, register host helpers once at startup via `js.registerTryCall` and `js.registerTryConstruct`.
- **No `try` prefix on Zig error unions (`!T`)**: Functions returning Zig error unions (`![]u8`, `!WebGL`, `!WebAssembly.Module`) use plain names (`readAlloc`, `fromCanvas`, `getUri`) and are called with Zig's `try` keyword.

### String & Serialization Outputs (`(buf)`, `~Alloc`, `~Writer`)

APIs that extract UTF-8 text or serialize data follow a three-tier suffix convention:

- **Un-suffixed `(buf: []u8)`**: Writes directly into a caller-provided slice with zero heap allocations and returns `[]u8` (or `?[]u8` when nullable), e.g. `String.read(buf)`, `String.readHandle(h, buf)`, `URL.getHref(buf)`, `WebSocket.url(buf)`, `InputEvent.data(buf)`, `RTCConfiguration.stringify(buf)`.
- **`~Alloc(allocator: std.mem.Allocator)`**: Allocates an exact-sized slice owned by the caller (`![]u8` or `!?[]u8`), e.g. `String.readAlloc`, `String.readHandleAlloc`, `WebSocket.urlAlloc`, `Element.getAttributeAlloc`, `Object.getStringAlloc`, `Array.toStringsAlloc`, `RTCConfiguration.stringifyAlloc`.
- **`~Writer(writer: *std.Io.Writer)`**: Streams bytes into any `*std.Io.Writer`, e.g. `String.readWriter`, `String.readHandleWriter`, `Element.getValueWriter`, `InputEvent.dataWriter`, `RTCConfiguration.stringifyWriter`. Pair with `std.Io.Writer.Allocating` (`clearRetainingCapacity()`, `&w.writer`, `w.written()`) for reusable growable buffers without per-call allocations.

### `~Handle` Overloads and Lengths (`len`, `size`, `length`)

- **`~Handle`**: Marks raw `webapi.Handle` variants alongside typed or slice APIs (`String.readHandle*`, `String.decodeHandle`, `RegExp.testHandle` / `execHandle`, `RegExp.Match.groupHandle`, `CompressionStream.compressHandle`, `DecompressionStream.decompressHandle`, `WebSocket.sendHandle`, `HTMLIFrameElement.setSrcHandle`, `js.boolHandle`, `js.setTimeoutHandle` / `clearTimeoutHandle`).
- **Counts and sizes**: Indexed sequence and list wrappers (`Array`, `Uint8Array`, `RegExp.Match`, `dom.TokenList`, `File.List`, `DataTransfer.ItemList`, `MediaStreamTrack.List`, `MediaDeviceInfo.List`, `RelatedApplication.List`) use **`len()`** (`usize`). Byte-capacity and `Set`-like `.size` properties (`Blob.size`, `File.size`, `WebGPU.Buffer.size`, `URL.SearchParams.size`, `WebGPU.SupportedFeatures.size`) use **`size()`**. `String.length()` and `ShaderModule.CompilationMessage.length()` retain **`length()`** because they measure UTF-16 code units rather than UTF-8 byte `.len`.

## Running Unit Tests, Formatting & Docs

Host-side unit tests use the in-memory mock in [`src/testing/zjb.zig`](src/testing/zjb.zig) to verify wrapper behavior and detect handle leaks or double-frees without a browser:

```bash
# Run unit tests
zig build test

# Check Zig source formatting (omit -Dfmtcheck=true to format in place)
zig build fmt -Dfmtcheck=true

# Emit API documentation (zig-out/www/docs/), landing page (zig-out/www/), and example (zig-out/www/example/)
zig build docs
```

On pushes to `main`, [`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs formatting checks, unit tests, and `zig build docs`, and deploys `zig-out/www` to [GitHub Pages](https://dasimmet.github.io/zig-webapi/).

## Example Project

A complete interactive browser example lives in [`example/`](example/):

- [`example/build.zig`](example/build.zig) & [`example/build.zig.zon`](example/build.zig.zon) — standalone package configuration consuming `webapi` via `.path = ".."`.
- [`example/src/`](example/src/) — modular multi-file application ([`main.zig`](example/src/main.zig), [`App.zig`](example/src/App.zig), and per-API demo modules) showcasing `WebGL` + `CanvasRenderingContext2D` ([`WebGLDemo.zig`](example/src/WebGLDemo.zig)), `WebGPU` render + compute pipelines ([`WebGPUDemo.zig`](example/src/WebGPUDemo.zig)), typed DOM & keyboard events ([`DomEventsDemo.zig`](example/src/DomEventsDemo.zig)), `fetch` + `download.bytes` ([`FetchDemo.zig`](example/src/FetchDemo.zig)), `Crypto` ([`CryptoDemo.zig`](example/src/CryptoDemo.zig)), `Wasi` ([`WasiDemo.zig`](example/src/WasiDemo.zig)), `Worker` ([`WorkerDemo.zig`](example/src/WorkerDemo.zig) + [`worker.zig`](example/src/worker.zig)), `WebSocket` + `Fetch` via `ntfy.sh` ([`NtfyDemo.zig`](example/src/NtfyDemo.zig)), `WebAudio` playback ([`WebAudioDemo.zig`](example/src/WebAudioDemo.zig)), live microphone capture + `AnalyserNode` waveform/level meter & device enumeration ([`AudioInputDemo.zig`](example/src/AudioInputDemo.zig)), live camera `HTMLVideoElement` preview & canvas frame snapshot ([`VideoInputDemo.zig`](example/src/VideoInputDemo.zig)), `Geolocation` ([`GeolocationDemo.zig`](example/src/GeolocationDemo.zig)), `Share` ([`ShareDemo.zig`](example/src/ShareDemo.zig)), and `DragEvent` + `File.List` metadata ([`DragDropDemo.zig`](example/src/DragDropDemo.zig)).
- [`example/static/`](example/static/) — HTML, CSS, ES6 module bootstrap, `data.json`, [`blue-beep.mp3`](example/static/blue-beep.mp3), and [`dice.svg`](example/static/dice.svg). The Zig example fetches the six-face SVG atlas at startup, decodes it with `webapi.Image`, draws it to a detached canvas, and uploads the bitmap as a WebGL texture.

Build and serve it locally:

```bash
cd example
zig build serve
```

Then open <http://127.0.0.1:8080> in a WebGL-capable browser. To build `example/zig-out/www/` without starting the HTTP server, run `zig build` inside `example/`.
