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
