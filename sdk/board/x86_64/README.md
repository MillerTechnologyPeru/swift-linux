# Generic x86_64 (UEFI)

A bootable A/B GPT image for any 64-bit UEFI PC and for QEMU: an ESP with GRUB
EFI (`bootx64.efi`), `grub.cfg` and `grubenv`, and two EROFS root slots. It is
built to boot on arbitrary hardware, so it carries the full desktop GPU stack
(Intel, AMD, NVIDIA, virgl), the common storage and Wi-Fi drivers, and the
firmware for them.

## Intel Macs (2015 MacBook Pro)

The 2015 MacBook Pro (MacBookPro11,4 / 11,5 15-inch, MacBookPro12,1 13-inch)
boots this image from a USB stick: hold Option at power-on and pick "EFI
Boot". The image carries what those Macs need, and costs other PCs nothing:

| Part | Driver | Where |
|---|---|---|
| Keyboard, trackpad | `hid-apple`, `bcm5974` | kernel, built in |
| Wi-Fi (BCM43602, PCIe) | `brcmfmac` with `BRCMFMAC_PCIE` | kernel, plus linux-firmware `brcm/` |
| Audio (Cirrus CS4208) | `snd-hda-codec-cs420x` | kernel module |
| Fans, sensors | `applesmc` | kernel, built in |
| GPU switch, backlight (15-inch) | `apple-gmux` | kernel, built in |
| Radeon R9 M370X (15-inch) | `radeon` / `amdgpu` | kernel, plus linux-firmware Radeon |

On these models the keyboard and trackpad are wired over USB: the `applespi`
driver's header says the USB pins are connected on the MacBookPro12 and
earlier, and that the SPI wiring starts with the 2016 models.

Not covered:

- Macs with a T2 chip (2018 and later): the internal SSD and keyboard need
  out-of-tree drivers, and Secure Boot must be set to No Security.
- 2016 and later MacBook Pros: SPI keyboard and trackpad (`applespi`).
- The FaceTime camera (out-of-tree driver), Thunderbolt, and the 13-inch's SD
  card reader.
- Pre-2009 Macs with 32-bit EFI: only the x86_64 GRUB is built.

Not yet verified on a Mac. Open: which of `radeon` and `amdgpu` drives the
R9 M370X, and whether the Intel GPU stays available on the 15-inch when booted
this way.

## Wi-Fi firmware

Broadcom (`bcm43xxx`) and Intel (iwlmvm: 3160 and 7000 series through Wi-Fi 6E
and 7) firmware, plus the Radeon microcode, are in the image. Intel's sets are
about 170 MB before compression. Older Intel cards that need the `iwldvm`
driver (the 5000 and 6000 series) are not built.

## GPD Pocket and GPD Win (first generation)

Atom x7-Z8750 (Pocket) and Z8700 (Win) Cherry Trail handhelds. Reports from
users of these devices say they ship 32-bit UEFI firmware on a 64-bit CPU
(not checked here), which ignores `bootx64.efi`. So the ESP also carries a
32-bit GRUB (`EFI/BOOT/bootia32.efi`, from `BR2_TARGET_GRUB2_I386_EFI`), and
the kernel has `CONFIG_EFI_MIXED` so that it can start the 64-bit kernel.
The same applies to 2006 to 2008 Intel Macs.

Also added for them: the Cherry Trail pin controller, the Goodix touchscreen
driver, and the Broadcom `bcm43xx` firmware set, which includes the GPD's
BCM4356 NVRAM file (`brcmfmac4356-pcie.gpd-win-pocket.txt`).

Not done:

- **Audio** is configured but unverified: the Cherry Trail SST DSP and the
  RT5645, RT5672 and RT5640 machine drivers are built as modules, and the
  `firmware-extra` INTEL_SST group installs `intel/fw_sst_22a8.bin` (Buildroot's
  own option installs only the Bay Trail blob). The Pocket and Win may also
  need an ALSA UCM profile for the `cht-bsw-rt5645` card to unmute the
  speakers; none is shipped for it.
- **Wi-Fi binary.** The NVRAM file is installed; I did not find
  `brcmfmac4356-pcie.bin` in the firmware tarball under that name, so the
  Wi-Fi may still need a firmware file placed by hand.
- **Rotation of the text console** past what the kernel does itself: the
  console follows the panel quirk automatically (`fbcon` rotation is on).
- Not tested on either device.

### Rotation

The kernel rotates the text console for these panels by itself (it matches the
GPD Pocket, Pocket 2, Win and Win 2 by DMI name). The Sway session does not
read that, so `session.d/30-rotate.sh` copies the console's rotation
(`/sys/class/graphics/fbcon/rotate`) onto the built-in output (the first
connected eDP or DSI connector) before EmulationStation starts, and games the
frontend launches inherit it. An upright panel is left alone. To force a
value, put `auto`, `0`, `90`, `180` or `270` in
`~/.config/swift-linux/display-rotation`. There is no entry for it in
EmulationStation's own menu yet.

