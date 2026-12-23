# CTL Chromebook J2 / J4 (jerry)

Rockchip RK3288 Chromebook, 11.6", Mali-T760 (panfrost), 2 GB of RAM and a
16 GB eMMC. **Definition only** - not built or verified here. Boots through
Depthcharge in developer mode (see `sdk/board/chromebook-common/README.md`),
32-bit: the kernel partition holds a FIT image with a `zImage`.

## Names

| Name     | Where it is used                                         |
|----------|----------------------------------------------------------|
| `jerry`  | the mainline device tree, `rk3288-veyron-jerry`, and here |
| `veyron` | the board family; the postmarketOS device is `google-veyron` |
| J2 / J4  | CTL's model names for this machine                       |

## Hardware

Taken from the mainline device tree (`rk3288-veyron-jerry.dts` and the
veyron includes), not from a running unit:

- Wifi and bluetooth: Marvell 88W8897 on SDIO (`mwifiex_sdio`, `btmrvl_sdio`),
  firmware `mrvl/sd8897_uapsta.bin`.
- Storage: eMMC on the DesignWare controller, and an SD slot.
- Keyboard, battery and lid: the ChromeOS embedded controller on SPI.
- Trackpad: HID over I2C. TPM: Infineon SLB9645 on I2C.
- Audio: MAX98090 codec.

## Memory and storage

With 2 GB of RAM and 16 GB of eMMC, the root slots are 1 GiB each, not the
3 GiB the other Chromebooks reserve (`post-image.sh` in the family directory).
A slot still grows past that when a rootfs is larger, so the size is only the
room left for an update.

## Open questions

- The FIT's kernel entry (`kernel_noload`, zImage, uncompressed) follows the
  usual veyron layout but has not been checked on a unit.
- panfrost needs LLVM on the target (`sdk/defconfig/gpu/panfrost.config`), which
  is a large part of a 2 GB device's image.
- No armv7 toolchain seed builds a whole image yet; the armv7 SDK and the
  32-bit companion are what exist.
