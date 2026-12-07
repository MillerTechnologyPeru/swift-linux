# Apple iBook G4 (PowerBook6,7)

PowerPC G4 (7447A) with AltiVec, Mobility Radeon 9550 (M12, r300 family),
AirPort Extreme (BCM4318, b43), gmac Ethernet (sungem), Kauai ATA, an ADB
keyboard and a USB trackpad on the PMU, and a TAS3004 codec on I2S
(snd-aoa).

The image adapts the QEMU mac99 board (`sdk/board/ppc`) to boot from a USB
stick through Open Firmware:

- an Apple partition map, since Open Firmware cannot read GPT;
- an HFS boot partition (2) holding `zImage.pmac`, an ELF Open Firmware
  loads, and `ofboot.b`, the CHRP boot script it runs, typed `tbxi` in the
  blessed folder;
- the EROFS root (3), which the boot script passes as `/dev/sdb3`: the
  internal disk is `/dev/sda`, and an Apple partition map has no UUIDs.

Write the image to a stick, then hold Option at power-on and pick it, or
enter Open Firmware (Cmd-Option-O-F) and type:

    boot ud:2,\\:tbxi

Sway starts on the first virtual terminal with Mesa's R300 driver and the
GLES2 renderer. The EmulationStation frontend launches through Sway when
selected at build time. The USB image has no persistent data partition.

## Internal disk layout

From Leopard on the iBook, run `sh resize-internal-disk.sh` to inspect the
internal disk and preview the resize. Run `sh resize-internal-disk.sh --apply`
to shrink Macintosh HD to 40 GiB and create a 128 MiB HFS+ boot volume
(`SwiftBoot`) and a root volume (`SwiftRoot`) using the remaining space.
Disk Utility formats the root volume as HFS+ as a placeholder for EROFS.

Swift Linux mounts a volume labelled `swift-data` at `/data` when one is
available: ext4, or non-journaled HFS+. Use ext4 (`mkfs.ext4 -L swift-data
/dev/sdXN` on Linux): the 32-bit PowerPC kernel's HFS+ driver crashes in
`hfsplus_bnode_move` (a `kunmap_local` warning) on the first write and then
corrupts the catalog, and Mac OS X cannot read ext4 and offers to initialise
it, which must be declined. HFS+ remains supported for a kernel that fixes
the driver: make it case-sensitive, because `/data` holds the home directory
and `/tmp`, where Linux software expects letter case to matter ("Case-sensitive
HFS+" in Disk Utility, or `mkfs.hfsplus -s -v swift-data /dev/sdXN`; a
"Journaled" volume mounts read-only). With the default internal layout, which
has no such volume, `/data` uses RAM, so changes there are lost on reboot.

Verify the resulting partition numbers with `diskutil list`. Installing
Swift Linux requires writing the EROFS image to the root partition and
setting `root=` in the CHRP script to that partition's Linux device name.
With `SwiftBoot` at `disk0s4` and `SwiftRoot` at `disk0s5`, copy the
kernel to `SwiftBoot` as `zImage` and set `root=/dev/sda5` in the copy
of `ofboot.b` on that volume. From Leopard, unmount `disk0s5` before
writing the EROFS image to `/dev/rdisk0s5`.

Once the boot line is in place, `install-internal.command` installs or
updates a build from Leopard. Copy it into a folder with the build's
`zImage.pmac` (or `zImage`) and `rootfs.erofs` - every build leaves it in
`images/` beside them - and double-click it, or run it from Terminal. It
finds the boot volume (`LinuxBoot` or `SwiftBoot`, or `BOOT_VOLUME=<name>`),
writes the root image to the partition the boot line's `root=/dev/sdaN`
names (`disk0sN`), replaces the kernel (keeping the old one as
`zImage.previous`), and reads both back to verify them. It will not write
to the running Mac OS X volume, the boot volume, or a partition too small
for the image. `--dry-run` shows what it would do without writing.

The stock kernel wrapper, linked at `0x400000`, failed with `CLAIM failed`
on this iBook: its 7 MiB image overlaps the firmware's `0x800000`
`load-base`, where Open Firmware has already loaded the file. The board's
kernel patch (`patches/linux`) links the wrapper at `0x2000000` instead.
Keep Leopard's default startup selection and test a new kernel with a
one-time Open Firmware boot.
