# Perry's Darwin Swift runtime in the image

Perry runs Swift programs built for iOS (arm64) and macOS (x86_64) by loading
Darwin's Swift runtime, standard library and overlays as Mach-O libraries,
the same way it loads the program. Those libraries are Darwin code: they
can only be compiled on a Mac, with Xcode and Apple's SDKs. Buildroot runs on
the Linux runner and cannot build them.

This document describes how swift-linux builds that layer on GitHub-hosted
Macs, as Perry's own CI does, **before** the Buildroot build, and hands it to
Buildroot so that it is packaged into the rootfs of the arm64 and x86_64
images.

It is a design for the mechanism; nothing here is implemented yet.

## What Perry's CI does

Perry's `Tests` workflow (`.github/workflows/test.yml` in
MillerTechnologyPeru/Perry) builds the layer in three jobs, and its Linux
test jobs consume the result:

| Job | Runner | What it runs | Artifact | Time |
| --- | --- | --- | --- | --- |
| `swift-stdlib` (matrix `iphoneos-arm64`, `macosx-x86_64`) | `xcode-27`, `DEVELOPER_DIR=/Applications/Xcode_27.2.app/...` | `Scripts/build-swift-runtime.sh <target>`: Swift's runtime and standard library from swift.org's sources (`PERRY_SWIFT_TAG`, default `swift-6.4.2-RELEASE`), then `check-runtime-provenance.sh`, and `check-armv8.sh` for arm64 | `perry-swift-stdlib-<target>` (3–4 MB) | about 1 h cold; seconds from its `actions/cache` (keyed on the script, the patch, `darwin-toolchain.sh` and the Xcode) |
| `swift-runtime` | `macos-26` | `Scripts/swift-runtime.sh`: the iOS Simulator runtime's arm64 libraries and Xcode's Swift 5.0 overlays, the overlays swift.org's sources do not have | `perry-swift-runtime-base` (12 MB) | under 30 min |
| `swift-overlays` (matrix arm64, x86_64; `needs` both above) | `xcode-27` | Unpacks the base (arm64 only) and the stdlib over it, then `Scripts/build-swift-overlays.sh <dir> <arch>`: Perry's own overlays and Swift frameworks from `Darwin/` (Foundation, Combine, SwiftUI, UIKit's, AppKit's, …) against the Xcode 27 SDKs. Then the provenance report and, for arm64, the Armv8.0 check | `perry-swift-runtime` (arm64, 43 MB), `perry-swift-runtime-x86_64` (44 MB) | 25–40 min |

The architectures differ:

- **arm64** is iOS's set, for `arm64-apple-ios18.0`. It is built on top of
  the simulator base.
- **x86_64** is the Mac's set, for `x86_64-apple-macos15.0`, plus Mac
  Catalyst (`x86_64-apple-ios18.0-macabi`). It has no base: everything in it
  is built from source.

On Linux, the loader finds the layer through one setting only:

- `PERRY_SWIFT_RUNTIME` names the directory (`Sources/PerryLoaderCore/image.c`).
- Requests for `/usr/lib/swift/...` and Swift frameworks are redirected
  into it.
- `libswift<Module>.dylib` and `libswift<Module>Additions.dylib` are looked
  up there.

If the variable is not set, there is no Swift runtime, and Swift programs
fail to load.

`xcode-27` is a GitHub-hosted larger runner label set up for the
MillerTechnologyPeru organization. It is not a self-hosted Mac: the jobs
report runner names like `GitHub Actions 1000015194`.

## What swift-linux needs

- **The arm64 and x86_64 images only.** perry32 (the armv7 and i386
  companions) and ppc have no Swift. Their Perry runs Objective-C and C
  programs, so nothing changes for the lib32 jobs or the iBook.
- **The layer built from the same Perry commit as the image's Perry.** That
  is `PERRY_VERSION` in `ports/package/tools/perry/perry.mk`.
  `build-swift-overlays.sh` builds the overlays from that commit's
  `Darwin/` sources, so its libraries and the image's providers must match.
- **The Mac work done before the image job starts,** with its output handed
  to Buildroot as an ordinary download. This keeps the project's rule:
  packages download binaries, and no compiled binaries are committed to git.
- **The loader finding the layer without anyone setting
  `PERRY_SWIFT_RUNTIME`.** Programs launched through binfmt_misc
  (`S07binfmt`), from EmulationStation or from a service do not pass through
  a login shell.

## Design

```
build-images.yml
 ├─ resolve                  (existing; also outputs perry-sha and whether
 │                            the layer exists for it)
 ├─ perry-darwin  ──uses──▶  build-perry-darwin.yml (workflow_call)
 │                             ├─ stdlib    xcode-27   matrix: arm64, x86_64
 │                             ├─ base      macos-26   arm64 only (see Licensing)
 │                             ├─ overlays  xcode-27   needs: stdlib, base
 │                             └─ publish   ubuntu     → release asset
 ├─ lib32                    (unchanged)
 └─ image                    needs: resolve, lib32, perry-darwin
      └─ Buildroot: perry-swift-runtime downloads the release asset
         → /usr/lib/perry/swift-runtime
```

### 1. `build-perry-darwin.yml`: the Mac half

This is a new workflow in swift-linux with two triggers:
- `workflow_dispatch`, for manual runs;
- `workflow_call`, so that `build-images.yml` can call it.

Its inputs:
- `perry-ref`: the Perry commit. It defaults to `PERRY_VERSION` read from
  `ports/package/tools/perry/perry.mk`.
- `arches`: a subset of `arm64 x86_64`.
- `force`: rebuild and replace an existing asset.

The jobs replicate Perry's, but check out Perry at `perry-ref` instead of
using `uses:` on Perry's workflow:
- `uses:` refs must be static, and the commit has to follow `perry.mk`.
- Perry's `Tests` workflow also runs fixtures and Linux tests, which
  swift-linux does not need.

1. **resolve.** Read the Perry commit and the arches. Check whether the
   release already has an asset for each arch at that commit, and skip the
   other jobs if it does. Most image builds then pay nothing on the Mac
   side: the layer is built once per Perry bump, not once per image.
2. **stdlib** (`xcode-27`, `DEVELOPER_DIR` as Perry's): the same steps as
   Perry's job:
   - `build-swift-runtime.sh`, then `check-runtime-provenance.sh`, then
     `check-armv8.sh` for arm64;
   - `actions/cache` with the same key recipe. Caches are per repository, so
     swift-linux's first build takes about an hour.
   - Leave `PERRY_SWIFT_TAG` at Perry's default, the release Perry tests
     with. Darwin's runtime does not have to match the Linux toolchain's
     Swift version (6.4.3 now): they never share a process.
3. **base** (`macos-26`, arm64 only): `swift-runtime.sh`. See
   [Licensing](#licensing-and-provenance) before enabling this job.
4. **overlays** (`xcode-27`): unpack the base and the stdlib, then run
   `build-swift-overlays.sh <dir> <arch>`. Keep Perry's source cache:
   - `.build/perry-foundation/packages`
   - `.build/perry-swiftui/upstream`
   - the SwiftUI submodules and checkouts
   - `~/Library/Caches/org.swift.swiftpm`

   Then run the provenance check (see below) and the Armv8.0 check.
5. **publish** (`ubuntu-latest`, `contents: write`):
   - Pack each arch as `perry-swift-runtime-<arch>-<sha12>.tar.zst`, with a
     `.sha256` beside it.
   - Upload both to a rolling release, `perry-darwin-latest`, in the same
     way `host-swift-latest` is managed in `build-toolchain.yml`.
   - Keep at most the last few commits' assets, so a rollback of
     `PERRY_VERSION` still finds its layer.

   Assets are named by commit and never overwritten (except with `force`),
   so a given URL always has the same contents.

Artifacts expire (Perry keeps them seven days), and a run's artifacts can't be
read from a different workflow run without the run ID. A release asset can
be downloaded by any image build and by anyone who builds locally, so the
layer goes there.

> Publishing to a public release needs the user's approval before the publish
> job is enabled.

### 2. `build-images.yml`: ordering

Changes to the workflow:

- **resolve** also outputs:
  - `perry-sha`, read from `perry.mk`;
  - `perry-arches`: the image arches that are arm64 or x86_64. This is empty
    for a ppc-only or device build on ppc.
- **perry-darwin** is a new job:
  - `needs: resolve`;
  - `if: needs.resolve.outputs.perry-arches != '[]'`;
  - `uses: ./.github/workflows/build-perry-darwin.yml`, passing the commit
    and arches.
  - When the assets already exist, it finishes in under a minute.
- **image** adds `perry-darwin` to its `needs`. Its `if` already reads
  `!cancelled() && needs.resolve.result == 'success'`; extend it so that a
  skipped `perry-darwin` (ppc) passes, and a failed one fails the arm64 and
  x86_64 images early. Without the failure check, the build would only
  fail at the download, hours into it.
- **The scheduled builds** are covered too: the nightly calls the same job,
  so a Perry bump merged during the day gets its layer before that night's
  image.

The image job runs on the self-hosted runner, and the Mac jobs run on
GitHub's machines, so the Mac work does not take the runner away from Linux
builds.

### 3. `perry-swift-runtime`: the Buildroot package

This is a new package in buildroot-ports,
`package/tools/perry-swift-runtime/`. It is third-party, so it does not go
in buildroot-swift.

```make
# Same commit as Perry's: the overlays are built from its Darwin/ sources.
PERRY_SWIFT_RUNTIME_VERSION = $(PERRY_VERSION)
PERRY_SWIFT_RUNTIME_ARCH = $(if $(BR2_aarch64),arm64,x86_64)
PERRY_SWIFT_RUNTIME_SOURCE = \
	perry-swift-runtime-$(PERRY_SWIFT_RUNTIME_ARCH)-$(shell echo $(PERRY_VERSION) | cut -c1-12).tar.zst
PERRY_SWIFT_RUNTIME_SITE = \
	https://github.com/MillerTechnologyPeru/swift-linux/releases/download/perry-darwin-latest
PERRY_SWIFT_RUNTIME_LICENSE = Apache-2.0 (Swift), MIT (Perry's overlays)
PERRY_SWIFT_RUNTIME_INSTALL_STAGING = NO

define PERRY_SWIFT_RUNTIME_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/lib/perry/swift-runtime
	cp -a $(@D)/. $(TARGET_DIR)/usr/lib/perry/swift-runtime/
endef

$(eval $(generic-package))
```

- **Config.in:**
  - `depends on BR2_PACKAGE_PERRY && (BR2_aarch64 || BR2_x86_64)`;
  - Perry's Config.in should `select` it on those architectures, so every
    arm64 and x86_64 image that has Perry gets it.
  - It must not be selected in the lib32 companion: the companions are
    armv7 and i386, so the architecture condition already excludes them.
- **Extraction:** the asset is a tar.zst. Add `host-zstd` to
  `PERRY_SWIFT_RUNTIME_DEPENDENCIES` and an extract command, or publish
  `.tar.gz` and skip both. The tar.gz is 40-odd MB, which is acceptable.
- **The hash:**
  - The layer is not reproducible (Xcode, SwiftPM fetches), so its sha256
    is only known after the Mac build.
  - Committing a `.hash` would make every Perry bump a two-step change:
    bump, wait for the Mac build, then commit the hash. Until the hash
    landed, the image job would fail on a mismatch.
  - Instead:
    - leave the package without a `.hash` (Buildroot only warns, since
      `BR2_DOWNLOAD_FORCE_CHECK_HASHES` is off);
    - in a `PERRY_SWIFT_RUNTIME_PRE_EXTRACT_HOOKS` hook, download the
      `.sha256` beside the asset and verify against it.
  - This matches the immutable, commit-named asset.
  - If strict hashes are wanted later, the publish job can push the
    `.hash` to buildroot-ports itself. That means a bot commit to master,
    which this project has avoided so far.
- **Seeded trees:** BR2_DL_DIR (`/mnt/br/dl`) caches the asset. The name
  changes with each Perry commit, so a stale copy is never reused.

### 4. Perry: a default for `PERRY_SWIFT_RUNTIME`

The loader already searches its own directory and `<exe>/../lib/perry` for
providers. The change, upstream in Perry, `Sources/PerryLoaderCore/image.c`:
when `PERRY_SWIFT_RUNTIME` is unset, use `<exe dir>/swift-runtime` if that
directory exists. On the image that is `/usr/lib/perry/swift-runtime`,
beside the providers, found through `/proc/self/exe` like them.

The environment variable still wins, so developers' setups and Perry's CI
(`-e PERRY_SWIFT_RUNTIME=...`) are unchanged.

Do not set the variable from `/etc/profile.d` as a substitute: binfmt_misc,
EmulationStation's launchers and OpenRC services would not see it.

### 5. Licensing and provenance

This is the part that decides what can be shipped.

- **x86_64** is built entirely from source:
  - Swift's runtime and standard library from swift.org (Apache-2.0 with the
    runtime library exception);
  - Perry's overlays (MIT), written against the SDKs' interfaces.

  `check-runtime-provenance.sh` (without `--report`) should pass on it. It
  can be published and shipped.
- **arm64's base** is Apple's own binaries:
  - the iOS Simulator runtime's libraries;
  - Xcode's Swift 5.0 overlays.

  Perry's CI only reports them (`--report`), "until none is left". The Xcode
  and SDK licence does not allow redistributing them, so they must not go
  into a public release or a public image.

The publish job enforces this with the provenance check in its strict mode,
and fails if it lists anything. For arm64 there are three options:

1. **Ship arm64 without the base** (recommended to start): run the overlays
   job on the stdlib alone. `build-swift-overlays.sh` says nothing in it needs
   the stdlib or the base, so the overlays build into an empty directory.
   - The result has the full source-built set: the runtime, the standard
     library and Perry's overlays.
   - Overlays that only the base supplies are missing. A program that
     links one of those fails to load, and names the library.
   - The provenance report from Perry's CI lists exactly which these are.
   - As Perry replaces them with source builds, the gap closes, with no
     change here.
2. Keep the base out of the image, and let the user add it on the device
   from their own Xcode, for example with a `perry-import-runtime` tool
   reading a copied simulator runtime. This is more work, and only needed
   if (1) leaves out something important.
3. Ship the base in private images only. Not recommended: the images and
   release are public.

### 6. Bumping Perry

The existing bump flow (versions and hashes only, no local builds) gains
nothing new for the person doing it:

1. Bump `PERRY_VERSION` and its hash in `perry.mk`, as now.
2. The next image build's `perry-darwin` job finds no asset for the new
   commit, builds and publishes it (about 40 minutes when the caches are
   warm, about 1 h 40 min cold), and then the image job downloads it.

A Perry commit whose Darwin build fails stops the arm64 and x86_64 images at
`perry-darwin`, before the self-hosted runner spends hours on them. The ppc
and lib32 builds are unaffected.

## Costs and risks

- **Cost:** macOS larger runners are billed even for public repositories.
  The expensive part runs once per Perry bump:
  - about 2 × (stdlib + overlays) on `xcode-27`, plus the base on `macos-26`
    if it is kept;
  - the stdlib cache cuts the stdlib step to seconds after the first build.
- **Runner access:** the `xcode-27` runner group must allow
  MillerTechnologyPeru/swift-linux, not only Perry. Check this in the
  organization's runner settings before the first run.
- **Xcode drift:** Perry pins `DEVELOPER_DIR` to Xcode 27.2.
  - Use the same value, ideally read from Perry's workflow at the commit,
    so the two never disagree.
  - When the runner image drops that Xcode, both repositories break
    together and are fixed together.
- **Network during the Mac build:** Foundation's and SwiftUI's builds fetch
  pinned packages, and swift-syntax's prebuilt macros, at build time. The
  source cache makes this rare, but a GitHub or swift.org outage fails the
  job; rerun it.
- **Size:** about 45 MB compressed per arch. Unpacked it is larger, which
  matters on the 4 GB images. Measure it after the first build, and compare
  with the space the image reserves for its rootfs.

## Implementation checklist

1. Check `xcode-27` runner group access for swift-linux.
2. Perry: default `PERRY_SWIFT_RUNTIME` to `<exe dir>/swift-runtime`. Push
   to Perry master, then bump `PERRY_VERSION`.
3. swift-linux: add `.github/workflows/build-perry-darwin.yml` (dispatch
   and call). Run it by hand for the current `PERRY_VERSION` with publish
   disabled, and inspect the artifacts and the provenance output.
4. Decide on arm64 (option 1 above) and enable publishing to
   `perry-darwin-latest` (needs the user's approval).
5. buildroot-ports: add `package/tools/perry-swift-runtime` (Config.in, .mk,
   sha256 check hook). Select it from Perry on arm64 and x86_64.
6. swift-linux: wire `perry-darwin` into `build-images.yml` (resolve outputs,
   the job, and the image job's `needs`/`if`).
7. Test: an x86_64 image in QEMU (see `x86-qemu-test-recipe` notes) running
   a Mac Swift fixture through binfmt_misc. Then the X55 (arm64) with an iOS
   Swift program.
