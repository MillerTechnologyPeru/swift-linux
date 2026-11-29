# Apple iBook G4 (PowerBook6,7)

PowerPC G4 (7447A) with AltiVec, Mobility Radeon 9550 (M12, r300 family),
AirPort Extreme (BCM4318, b43), gmac Ethernet (sungem), Kauai ATA, an ADB
keyboard and a USB trackpad on the PMU, and a TAS3004 codec on I2S
(snd-aoa). Not yet verified on hardware.

The QEMU mac99 board's image (`sdk/board/ppc`), without Perry, made to boot
from a USB stick through Open Firmware:

- an Apple partition map, since Open Firmware cannot read GPT;
- an HFS boot partition (2) holding `zImage.pmac`, an ELF Open Firmware
  loads, and `ofboot.b`, the CHRP boot script it runs, typed `tbxi` in the
  blessed folder;
- the EROFS root (3), which the boot script passes as `/dev/sdb3`: the
  internal disk is `/dev/sda`, and an Apple partition map has no UUIDs.

Write the image to a stick, then hold Option at power-on and pick it, or
enter Open Firmware (Cmd-Option-O-F) and type:

    boot ud:2,\\:tbxi

Graphics composite with pixman for now: Mesa's r300 driver for the Radeon
is not built yet. There is no data partition, so nothing persists across
boots.

## Internal disk layout

From Leopard on the iBook, run `sh resize-internal-disk.sh` to inspect the
internal disk and preview the resize. Run `sh resize-internal-disk.sh --apply`
to shrink Macintosh HD to 40 GiB and create a 128 MiB HFS+ boot volume
(`SwiftBoot`) and a root volume (`SwiftRoot`) using the remaining space.
Disk Utility formats the root volume as HFS+ as a placeholder for EROFS.

Swift Linux starts at the console on the iBook. It mounts a preformatted
ext4 volume labeled `swift-data` at `/data` when one is available. With
the default internal layout, `/data` uses RAM, so changes there are lost
on reboot. Persistent storage requires a separate ext4 volume.

Verify the resulting partition numbers with `diskutil list`. Installing
Swift Linux requires writing the EROFS image to the root partition and
setting `root=` in the CHRP script to that partition's Linux device name.
With `SwiftBoot` at `disk0s4` and `SwiftRoot` at `disk0s5`, copy the
kernel to `SwiftBoot` as `zImage` and set `root=/dev/sda5` in the copy
of `ofboot.b` on that volume. From Leopard, unmount `disk0s5` before
writing the EROFS image to `/dev/rdisk0s5`.

The original kernel wrapper failed with `CLAIM failed` on this iBook.
Keep Leopard's default startup selection and test the kernel with a
one-time Open Firmware boot. A kernel wrapper linked at `0x02000000`
avoids overlapping the input image at the firmware's `0x800000`
`load-base`. That wrapper still needs a hardware boot test.
