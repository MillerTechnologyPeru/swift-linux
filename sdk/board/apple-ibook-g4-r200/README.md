# Apple iBook G4, Radeon 9200 / 9000 (r200)

The 2003–2004 iBook G4s (PowerBook6,3 and PowerBook6,5): a G4 (7447 or
7455) with a Mobility Radeon 9200 or 9000. To the kernel and Open Firmware
these are the same as the 2005 model, so this board is
[`apple-ibook-g4`](../apple-ibook-g4/README.md), from the same USB stick
image layout and install steps. Only the graphics stack is different.

Current Mesa no longer has a driver for the r200 family: the classic r100
and r200 drivers were removed in Mesa 22. This board uses:

- **Mesa 21.3** (`ports/package/libs/mesa3d-legacy`), the last release with
  them, in place of Buildroot's Mesa. It builds the r200 driver, plus r300
  and softpipe, so the image also runs on the 9550 iBook.
- **A real X.org server** with the radeon driver (`xf86-video-ati`), EXA
  for 2D, and GLX over DRI2 for OpenGL. The r200 does OpenGL 1.3 in
  hardware, but it has no GLES 2. A Wayland compositor, or Xwayland, would
  render in software, so the desktop runs on X.org.

Build it with the xfce-xorg frontend (XFCE on an X.org server):

    device=apple-ibook-g4-r200 frontend=xfce-xorg

XFCE starts on the first virtual terminal through `xinit`
(`/usr/bin/xfce-session`). The X server's log is
`/var/log/Xorg.0.log`.

To check that OpenGL is the GPU's, run `glxinfo -B` in a terminal. It
should name the renderer `Mesa DRI R200` (or `ATI RV280`), not `softpipe`.
`glxgears` gives a rough speed.

The radeon module runs with `agpmode=-1` (`/etc/modprobe.d/radeon.conf`):
PCI GART instead of the UniNorth AGP bridge, which is the usual cause of
lockups on these machines. If the machine is stable, AGP is faster; remove
that file from an image to try it.

## Untested

This board has not been built or booted yet.

- Mesa 21.3 predates the toolchain (GCC 15, Python 3.14, Meson 1.12). The
  package works around the problems that are known, but a first build may
  find more.
- Buildroot's X.org server and radeon driver have not been used on
  PowerPC in this tree before.
