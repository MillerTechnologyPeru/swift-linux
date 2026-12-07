# Apple MacBook Pro, 2015

MacBookPro11,4 / 11,5 (15-inch, mid 2015) and MacBookPro12,1 (13-inch, early
2015): Intel Haswell/Broadwell, Iris or Iris Pro graphics (the 15-inch adds an
AMD Radeon R9 M370X), a Broadcom BCM43602 Wi-Fi card and a Cirrus Logic
CS4208 audio codec. **Definition only** - described in the tree, not built or
verified on hardware.

These are 64-bit EFI Macs, so this is the generic x86_64 image: a GPT disk
with an ESP, GRUB EFI (`bootx64.efi`) and the A/B slots. Write it to a USB
stick, hold Option at power-on and pick "EFI Boot". The board adds what the
generic image lacks for this hardware:

| Part | Driver | Added |
|---|---|---|
| Keyboard, trackpad | `hid-apple`, `bcm5974` | built in |
| Wi-Fi (BCM43602, PCIe) | `brcmfmac` with `BRCMFMAC_PCIE` | firmware: linux-firmware `brcm/brcmfmac43602-pcie*` |
| Audio (CS4208) | `snd-hda-codec-cs420x` | module |
| Fans, sensors | `applesmc` | built in |
| GPU switch, backlight (15-inch) | `apple-gmux` | built in |
| Radeon R9 M370X (15-inch) | `radeon` / `amdgpu` | firmware: linux-firmware Radeon |

The keyboard and trackpad are wired over USB on these models: the `applespi`
driver's header says the USB pins are connected on the MacBookPro12 and
earlier, and that the SPI wiring (and so `applespi`) starts with the 2016
models, which this board does not cover.

## Not covered

- Macs with a T2 chip (2018 and later): the internal SSD and keyboard need
  out-of-tree drivers, and Secure Boot must be set to No Security.
- 2016 and later MacBook Pros: SPI keyboard and trackpad.
- The FaceTime camera (out-of-tree driver) and the Thunderbolt controller.
- Pre-2009 Macs with 32-bit EFI: only the x86_64 GRUB is built.
- The SD card reader on the 13-inch.

## Not yet done

- Not built or verified. Open: which of `radeon` and `amdgpu` drives the
  R9 M370X, and whether the Intel GPU stays available on the 15-inch when
  booted this way.
- The generated image is named `x86_64` by the shared post-image script.
