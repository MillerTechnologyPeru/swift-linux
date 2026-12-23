# ASUS Chromebook Flip C100 (minnie)

Rockchip RK3288 convertible Chromebook, 10.1", Mali-T760 (panfrost), 2 or 4 GB
of RAM and a 16 GB eMMC. **Definition only** - not built or verified here.
Same family as jerry (`sdk/board/chromebook-rk3288/`), and the same boot
chain: Depthcharge in developer mode, a 32-bit FIT with a `zImage`.

## Names

| Name     | Where it is used                                           |
|----------|------------------------------------------------------------|
| `minnie` | the mainline device tree, `rk3288-veyron-minnie`, and here  |
| `veyron` | the board family; the postmarketOS device is `google-veyron` |
| C100     | ASUS's model name                                          |

## What differs from jerry

Read from the mainline device tree, not from a running unit:

- Bluetooth is a Broadcom BCM43540 on a UART, not Marvell's, so the Broadcom
  patch-RAM firmware chromebook-common installs stays; wifi is Broadcom on
  SDIO (`brcmfmac`).
- The panel is an AUO B101EAN01, and its backlight must not go below 1%.
- The trackpad is Elan's (`elan,ekth3500`), not HID over I2C.
- It is a convertible, with a touchscreen and tablet mode, which the shared
  session does not handle specially; see the tablet note in
  `sdk/board/chromebook-scarlet/README.md`.

Memory and the root slot size are as in jerry's README.
