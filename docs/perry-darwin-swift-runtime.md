# Perry's Darwin Swift runtime

Perry loads Mach-O Swift libraries alongside its Linux providers. Buildroot
installs the libraries in `/usr/lib/perry/swift-runtime`, next to the loader.
Perry finds that directory by default, including when launched through
binfmt_misc. Set `PERRY_SWIFT_RUNTIME` to use a different directory.

The arm64 layer targets iOS. The x86_64 layer targets macOS and Mac Catalyst.
The 32-bit companions and PowerPC do not install a Swift layer.

## Build and install

`build-perry-darwin.yml` builds Swift's runtime and standard library from
swift.org sources and Perry's frameworks and overlays from its `Darwin/`
sources. The jobs run on GitHub-hosted `xcode-27` runners with Xcode 27.2 and
use `iphoneos-arm64` or `macosx-x86_64` for the standard library. The
standard library and the overlays are separate jobs that run in parallel,
since the overlays build against the SDK's interfaces; a Linux job then
merges the two into one runtime directory. Each half passes the strict
provenance check, and on arm64 the Armv8.0 instruction check, and the merged
directory passes the provenance check again. Perry's fixture build still uses
the simulator SDK for reference runs.

`build-images.yml` calls the runtime workflow for the requested arm64 and
x86_64 images, including scheduled builds. A runtime failure stops the
64-bit image jobs before Buildroot runs. For manual runs,
`perry-ref` defaults to the commit in `ports/package/tools/perry/perry.mk`,
`arches` defaults to `["arm64","x86_64"]`, and `force` rebuilds assets
already present.

The workflow uploads `perry-swift-runtime-<arch>-<sha12>.tar.gz` and its
`.sha256` to the existing `perry-darwin-latest` release. It reuses a matching
pair and retains the five newest archives per architecture for rollback. The
rolling release must exist before the first upload.

Buildroot's `perry-swift-runtime` package selects the asset by target
architecture and `PERRY_VERSION` and checks the downloaded archive against
its companion checksum before extraction. The runtime and the providers must
come from the same Perry commit. A Perry bump updates the source version and
hash in ports. The next image build produces any missing runtime assets.

## Arm64 library coverage

The [earlier arm64 overlay job](https://github.com/MillerTechnologyPeru/Perry/actions/runs/46300147778/job/141463435990)
reported nine libraries supplied only by the simulator base. The source-built
layer omits them pending source implementations.

- `libswiftARKit.dylib`
- `libswiftAppleArchive.dylib`
- `libswiftCoreAudio_Private.dylib`
- `libswiftCoreMIDI.dylib`
- `libswiftPassKit.dylib`
- `libswiftRemoteMirror.dylib`
- `libswiftSpatial.dylib`
- `libswiftVideoToolbox.dylib`
- `libswiftWatchKit.dylib`

The compiled arm64 Swift fixtures `Hourglass`, `Journal`, and `Tempo` have
no direct or transitive load commands for those libraries in the inspected
CI artifacts. No fixture is expected to fail because of the omissions. The source-built arm64 fixture run is the
end-to-end check. An application that requires an omitted library can fail
to load until a source-built implementation is available.
