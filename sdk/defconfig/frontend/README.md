# Frontends

The user-facing shell of an image, one fragment per frontend. The image
profile includes `emulationstation.config` as the default; a board switches
by including a different fragment from its `board.config`:

    include sdk/defconfig/frontend/gmenu2x.config

or, without touching the board, per build:

    ./generate-config.sh --arch x86_64 --profile image --frontend minimal
    FRONTEND=minimal ./build-images.sh x86_64

That works because generate-config emits the board.config after
image.config and later assignments win: each non-default fragment first
negates the default frontend's packages (`# ... is not set`), then enables
its own. A fragment is emitted at most once, so a board include never
duplicates the default.

| Fragment | For | Status |
|---|---|---|
| `emulationstation.config` | GL(ES)-capable gaming devices, the default | working |
| `minimal.config` | bring-up: verifying a board boots, and short build cycles | working |
| `gmenu2x.config` | armv5 / devices with no OpenGL ES (framebuffer) | definition only |
| `banana.config` | dual-screen handhelds (Anbernic RG DS): BananaOS's banana-ui on both panels through KMS, games through RetroArch's KMS driver | packaged, cross-compiles for arm64; not yet booted |
| `jwm.config` | lightweight X11 desktop on Cage and rootful Xwayland, with xterm | tty1 autologin |
| `wlmaker.config` | Window Maker-style Wayland desktop: wlmaker's dock, clip and root menu, with foot | packaged, cross-compiles for 32-bit PowerPC; not yet booted |
| `cacao.config` | The Cacao desktop: a Swift compositor on wlroots with a menu bar, dock, settings, lock screen and a greetd login screen, drawn with Cacao's SwiftUI (arm64/x86_64, GPU with EGL and GLES) | packaged, kconfig-validated, not yet built or booted |
| `xfce.config` | desktop use: XFCE on X.org, Greybird theme by default | packaged + kconfig-validated, not yet booted |
| `xfce-xorg.config` | XFCE on a real X.org server instead of cage and Xwayland, for GPUs with GLX but no GLES 2 (`apple-ibook-g4-r200`) | kconfig-validated, not yet built |
| `gnome.config` | desktop x86_64/arm64 machines | working: builds, boots to a gdm greeter (no autologin), and logs in to a GL-accelerated GNOME session; `util/boot-verify.sh` checks the whole path |
| `phosh.config` | Android-phone form factors (oneplus-*, xiaomi-*) | placeholder: Buildroot has no phosh/phoc packages |

Boards with working DRM/KMS and no hardware GLES2 can set
`WLR_RENDERER=pixman` in their login profile. The JWM session then uses
shared-memory Xwayland buffers and software compositing in Cage. The current
Cage package still needs EGL, GLES and GBM libraries at build time. Mesa
softpipe can provide them, as in `sdk/defconfig/gpu/softpipe.config`.

The placeholders document intent and the packaging work each needs; they
deliberately set nothing a build could half-apply.

`minimal.config` is the odd one out: rather than a shell someone would choose
to use, it is the smallest thing that proves a board works - sway, its bar and
foot, with the game frontend, the emulators and the compatibility layers
unwound. On x86_64 that is 34 fewer packages, and the ones it drops are the
expensive builds (RetroArch and ten cores, QEMU with its system targets, VLC,
Ruffle's Rust toolchain, LOVE, Solarus, the prebuilt Wine). Boot it first, then
build the frontend you actually want.
