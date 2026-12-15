# Darwin framework parity plan

## Scope and baseline

Audit of swift-linux at `b2d8c3614512eb8b7890926d08a60d0ec229e01b`, ports at `c70a21189937cef811ea5d02dbdacd941d353791`, and Perry at `a4d2cc37a1bfa04f9579960fbd6023d2df7ab223`.

Target the public OS X 10.5 and iOS 6.0 framework contracts, including platform-specific frameworks. Keep AppKit and UIKit Perry-only. Put reusable implementations for every other framework in independently usable Swift packages, with Perry adapters where Darwin ABI compatibility requires them. A framework can share an engine while retaining its own public API and availability rules.

The inventory contains 165 platform/framework entries and 53,552 candidate rows, including repeated names across frameworks and selectors. Twenty entries are absent from the current SDK and 19 have no eligible candidates.

This is a source-level audit and a delivery plan. No provider was changed or built as part of this audit. The historical SDKs were unavailable. The inventory uses Xcode 27.2 macOS and iPhoneOS headers filtered by introduction and obsoletion where present, plus historical framework inventories. Removed APIs, 32-bit declarations, unversioned declarations and reorganized umbrellas make this an incomplete proxy for the requested SDKs. Establish the historical baseline before treating counts as a release target.

## Implementation status

The first CoreMedia slice connects Perry's time arithmetic and sample timing to PureSwift/Media's MediaCore on 64-bit ARM and x86-64. The provider preserves Perry's Darwin C layout and epoch handling. The integration is included in the pinned upstream Perry revision bb514cd29dc03a39248f5acf8d35a2ebdd3ad271. Other architectures retain the existing implementation.

The bridge smoke check and isolated provider timing checks passed on macOS. A complete Linux cross-build and loader execution remain unverified. CoreMedia buffer ownership and format descriptions still use Perry's implementation. CoreVideo, AudioToolbox, VideoToolbox and AVFoundation consolidation remain open.

To check the bridge with extracted, patched Perry and pinned Media sources, run `util/check-coremedia-bridge.sh PERRY_SOURCE MEDIA_SOURCE`.

## What the scan found

- PureSwift/Media already contains CoreMedia, CoreVideo, VideoToolbox, AudioToolbox and AVFoundation modules. Its Buildroot recipe enables those products through `BR2_PACKAGE_SWIFT_MEDIA_AVFOUNDATION`. Perry still has separate implementations. For example, `CMTimeMake` occurs in Media's `CoreMedia/CMTime.swift` and Perry's `PerryAVFoundation/Time.swift`. Media uses FFmpeg/SDL/Cacao and Perry uses GStreamer in parts of its implementation. Share engines only after comparing behavior and ownership.
- Perry's `PerryCoreMIDI/MIDIServices.swift` contains MIDI client and port APIs backed by ALSA. The package product exists but `PERRY_PRODUCTS` omits it in the inspected image recipes. Promote the implementation into a reusable Swift module and package it, then route CoreMIDI to its adapter.
- CoreText matches are concentrated in UI provider sources. Move font and shaping work behind a shared provider using FreeType and HarfBuzz, with CoreText adapters and UI consumers. A matching method in UIKit does not establish a usable CoreText framework.
- Silica supplies a Swift CoreGraphics ABI layer and Cairo rendering. Perry has its own CoreGraphics, ImageIO and CoreImage code. Extract reusable image decoding, filtering and composition engines, then remove duplicate implementations after compatibility checks.
- CoreModel and CoreModelSQLite provide persistence foundations. PerryCoreData already imports them, but Cocoa object lifecycle, concurrency and migration semantics need independent verification.
- OpenAL and BLAS/OpenGL host libraries offer useful backend symbols on the inspected PowerPC staging image. Their exported names do not establish Darwin ABI compatibility or availability on every architecture. Accelerate also requires vDSP and vImage work beyond BLAS.
- QuickLook source in Perry covers thumbnail functions, while the inspected image product lists omit PerryQuickLook. Preview generation, provider discovery and interactive previews need a shared engine and separate UI integration.
- Security, networking, hardware and legacy services contain substantial unmatched surfaces. Some Apple services depend on external infrastructure that Linux cannot reproduce independently.

## Reading the audit

The companion `sdk-parity-frameworks.csv` gives one row per platform and framework, including frameworks absent from the current SDK and proposed owners. `sdk-parity-audit.csv` splits the counts by class, protocol, instance and class selectors, protocol selectors and C names. The separately generated `sdk-parity-symbols.csv` provides platform, framework, kind, owner, name, availability and source paths.

In the repository, the two CSV files contain counts and proposed owners. The per-symbol CSV is a separate audit artifact and should be generated outside the repository from the selected SDK.

Counts are candidate names, not verified exports. A name is counted once per framework and kind, with these mutually exclusive summary categories in priority order.

1. `shared_perry_source` matches a Perry source declaration outside AppKit and UIKit.
2. `ui_only_source` matches only those two UI providers.
3. `native_swift_source` matches a mapped dependency's top-level Swift name.
4. `linux_library_name` matches an export in a PowerPC staging library.
5. `unmatched` has no match under these rules.

The detailed evidence columns retain overlapping Perry and native matches. Protocol selector matches are name-based and may also match methods on a class with the same name. Source matches can include stubs, conditional code and products omitted from an image. They do not verify signatures, class ownership across the loader, exported symbols or behavior. Native Swift names do not establish Darwin C or Objective-C ABI. A library match does not establish routing. `versioned_candidates` have a usable introduction annotation, while `unversioned_candidates` lack one. Some headers failed to parse. A zero-candidate framework can be a modern umbrella or an unavailable historical framework and must be reviewed manually. Struct layouts, enum values, macros, inline functions and Swift-only interfaces are outside this name audit.

## Shared framework snapshot

Each cell shows total candidates followed by shared Perry, UI-only, native Swift, Linux library and unmatched counts. A dash means the framework was not scanned for that historical platform. “0 · review” requires manual investigation. The same name can appear in multiple frameworks due to re-exports.

| Framework | OS X proxy | iOS proxy |
|---|---|---|
| Accelerate | 2596 · 445 / 0 / 0 / 148 / 2003 | 2554 · 507 / 0 / 0 / 148 / 1899 |
| AddressBook | 304 · 0 / 0 / 0 / 0 / 304 | 161 · 0 / 0 / 0 / 0 / 161 |
| AudioToolbox | 319 · 99 / 0 / 8 / 0 / 212 | 288 · 111 / 0 / 10 / 0 / 167 |
| AudioUnit | 35 · 15 / 0 / 0 / 0 / 20 | 44 · 21 / 0 / 2 / 0 / 21 |
| CFNetwork | 181 · 121 / 0 / 0 / 0 / 60 | 201 · 134 / 0 / 0 / 0 / 67 |
| CoreAudio | 50 · 29 / 0 / 0 / 0 / 21 | 0 · review |
| CoreData | 387 · 198 / 0 / 0 / 0 / 189 | 503 · 267 / 0 / 0 / 0 / 236 |
| CoreFoundation | 961 · 868 / 0 / 0 / 0 / 93 | 1056 · 960 / 0 / 0 / 0 / 96 |
| CoreGraphics | 650 · 303 / 0 / 136 / 0 / 211 | 458 · 211 / 0 / 140 / 0 / 107 |
| CoreImage | 1742 · 213 / 0 / 0 / 0 / 1529 | 1660 · 168 / 0 / 0 / 0 / 1492 |
| CoreMIDI | 125 · 23 / 0 / 0 / 0 / 102 | 145 · 23 / 0 / 0 / 0 / 122 |
| CoreText | 211 · 0 / 155 / 0 / 0 / 56 | 259 · 0 / 177 / 0 / 0 / 82 |
| CoreVideo | 196 · 117 / 0 / 5 / 0 / 74 | 165 · 115 / 0 / 5 / 0 / 45 |
| Foundation | 3472 · 2558 / 1 / 0 / 0 / 913 | 3311 · 2930 / 0 / 0 / 0 / 381 |
| IOKit | 338 · 108 / 0 / 0 / 0 / 230 | 81 · 38 / 0 / 0 / 0 / 43 |
| ImageIO | 302 · 98 / 0 / 0 / 0 / 204 | 327 · 105 / 0 / 0 / 0 / 222 |
| OpenAL | 98 · 2 / 0 / 0 / 91 / 5 | 93 · 2 / 0 / 0 / 91 / 0 |
| QuartzCore | 388 · 235 / 2 / 0 / 0 / 151 | 576 · 412 / 2 / 0 / 0 / 162 |
| QuickLook | 34 · 2 / 0 / 0 / 0 / 32 | 27 · 0 / 0 / 0 / 0 / 27 |
| Security | 1185 · 138 / 0 / 0 / 0 / 1047 | 224 · 191 / 0 / 0 / 0 / 33 |
| SystemConfiguration | 449 · 72 / 0 / 0 / 0 / 377 | 21 · 13 / 0 / 0 / 0 / 8 |
| AppKit | 6727 · 24 / 3613 / 0 / 0 / 3090 | — |
| UIKit | — | 3150 · 17 / 1850 / 0 / 0 / 1283 |
| AVFoundation | — | 1224 · 376 / 7 / 2 / 0 / 839 |
| CoreMedia | — | 326 · 111 / 0 / 21 / 0 / 194 |
| VideoToolbox | — | 0 · review |

## Delivery sequence

### 1. Establish the historical contract and repeatable gates

Obtain legitimately available 10.5 and iOS 6 SDKs and record SDK hashes, architectures and public header roots. Extend the existing `Perry-census/Documentation/Plans/sdk-symbol-coverage.md` scanner plan for old SDK formats and actual library exports. Walk umbrella re-exports and nested frameworks without double-counting. Preserve availability, weak linking, install names, selectors, protocol requirements and category ownership.

Generate a per-platform, per-architecture contract for C functions and globals, Objective-C classes and methods, constants, enum values, typedefs, layouts and calling conventions. Keep SDK header material outside the repository. Store counts, owner assignments, scanner code and approved evidence in the repository. Compare built ELF exports, loader routing and registered Objective-C methods against the contract. Track exported, forwarded, stubbed, unsupported and missing separately.

### 2. Unify media and audio

Make PureSwift/Media the owner of CoreMedia, CoreVideo, VideoToolbox, AudioToolbox and AVFoundation. Map Perry entry points to native implementations through narrow adapters. Decide explicitly which GStreamer paths remain necessary and test against FFmpeg-backed behavior before replacing them. Pin the dependency and enable the required products and transitive libraries in each Buildroot architecture profile.

Start with time arithmetic and invalid values, sample buffer timing and attachments, pixel buffer locking and lifetime, audio format descriptions, converters and file callbacks. Then cover playback, capture, queues, clocks, video codecs and error paths. Verify reference ownership, callback lifetime and struct layout at the ABI boundary. Track iOS availability independently from macOS.

Extract CoreMIDI from Perry into a reusable ALSA sequencer module. Cover endpoint discovery, input and output ports, packet lists, timestamps and hotplug. Add the product and loader route on supported targets, with explicit capability errors where ALSA is unavailable. Use OpenAL Soft for OpenAL and test device and context lifecycle through the Darwin adapter.

### 3. Unify graphics, text and numerical kernels

Use Silica as the CoreGraphics foundation and retain a stable C ABI bridge. Extract ImageIO format detection, metadata, incremental decoding and encoding into a reusable codec module. Extract CoreImage filter registration, image graphs and rendering from PerryQuartzCore. Create a reusable QuartzCore layer tree and animation engine with UI adapters.

Move CoreText out of UI providers. Implement font lookup, shaping, runs, frames and hit testing over FreeType, Fontconfig and HarfBuzz. Verify Unicode shaping, font fallback and glyph positioning against reference fixtures.

Provide Accelerate BLAS and LAPACK through OpenBLAS where supported. Implement or forward vDSP, vImage and vector math separately, including stride, aliasing, alignment and edge handling. Provide tested portable fallbacks where OpenBLAS is unavailable. Verify image and text output with reference fixtures and numerical operations with tolerance-based comparisons.

### 4. Complete data, networking and system services

Build Cocoa-facing CoreData semantics on CoreModel and SQLite, including managed object identity, contexts, fetches, change tracking, stores and migration. Create AddressBook and EventKit engines with persistent records, permissions and import/export. Add UI adapters for AddressBookUI and EventKitUI without making the engines depend on UIKit or AppKit.

Map CFNetwork and Foundation networking to shared HTTP, streams, cookies, proxies and TLS components. Build SystemConfiguration around Linux network state and configuration, with a NetworkManager or equivalent backend. Cover reachability notifications and asynchronous cancellation. Use swift-crypto and swift-certificates for primitives and trust evaluation, and design a persistent keychain backend with access controls and explicit failure behavior.

Define Linux backends for IOKit and related hardware services using sysfs, udev and appropriate device APIs. Map Bluetooth to BlueZ and location to a permission-aware system service. Treat sensors, telephony, accessory and device-specific APIs as capabilities with documented hardware requirements.

### 5. Cover remaining frameworks and legacy APIs

Use the framework worklist to assign each public contract to a native package. Graphite provides a starting point for QuickDraw and classic Toolbox APIs, and Scene provides scene and 3D primitives. Route OpenGL and OpenGL ES through the appropriate Linux GL/EGL libraries. Use the WebKit and JavaScriptCore packages for web APIs where their backends are available. Keep Objective-C adapters separate from native engines.

Implement QuickLook thumbnail and preview generation in a shared document engine, with optional UI presentation adapters. Extend PDF and document rendering using suitable Linux backends. Review removed frameworks such as QuickTime, AGL, JavaVM and AppleTalk against the historical SDK before assigning compatibility implementations.

For vendor services such as StoreKit, GameKit, iCloud, PassKit and social or telephony integrations, inventory the public contracts and identify which operations require Apple infrastructure, credentials or hardware. Implement portable local behavior and documented capability reporting. Full remote-service equivalence requires authorized service access and cannot be assumed from a local stub.

### 6. Verify and release by architecture

For each framework, produce a symbol ledger with an owner, implementation route, availability, evidence and behavior status. Require correct strong and weak exports, loader install-name resolution, Objective-C selector dispatch and ABI layout checks. A stub or unsupported operation remains open even when its name resolves.

Run native Swift clients and Perry-compiled Darwin API fixtures against each supported architecture and endianness. Include 32-bit ABI fixtures where the historical contract requires them, and exercise target-specific product lists and feature flags. Test callbacks, memory ownership, error paths and lifecycle behavior. Record explicit exceptions for unavailable external services with the evidence and remaining work.

Release a framework only when every historical public contract is implemented or explicitly tracked as an unresolved exception. Publish per-framework and per-architecture coverage separately from name-match counts.

## Dependency evidence

| Dependency | Role | Pinned revision |
|---|---|---|
| PureSwift/Media | Media frameworks and codecs | `c2ee197481fe5e9a7e4031288f4dd79242edce14` |
| PureSwift/Silica | CoreGraphics ABI and rendering | `eeca18404b86151252bbb0cfa390831e3d60510e` |
| PureSwift/Graphite | Classic Toolbox and QuickDraw | `4784f58292de02ac8b64e3d377d506eb53f90134` |
| PureSwift/swift-scene | Scene and 3D primitives | `1328b3bfedb3348868d34b6e4b4f86b40dcc8855` |
| PureSwift/CoreModel | Persistence foundation | `e94bc3abfd2b06df9c776fdc8166f68677993759` |
| PureSwift/WebKit | WebKit integration | `5464f5c80f9ac079bfccb467101b7704bc780b9d` |
| PureSwift/JavaScriptCore | JavaScript integration | `e36b00b5c8b277d5d8d7b93defe34111662b441e` |
| PureSwift/Cacao | Portable UI foundation | `15f013e0a37fc62240cfdbaabc4e8cdd68524c3d` |

Inspect `ports/package/tools/perry/perry.mk`, `ports/package/libs/swift-media/swift-media.mk` and the pinned upstream package manifests when changing product lists. Review `Sources/PerryLoaderCore/symbols.c` in Perry for routing. The inspected loader routes CoreText through UI providers.

Historical inventory references include the [Leopard system frameworks overview](https://leopard-adc.pepas.com/documentation/MacOSX/Conceptual/OSX_Technology_Overview/SystemFrameworks/SystemFrameworks.html) and the [iOS 6 technical overview](https://manualzz.com/doc/29873714/apple-ios-technical-overview). These inventories require confirmation against the original SDKs.
