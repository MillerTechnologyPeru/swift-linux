# Lenovo Chromebook Duet (krane)

MediaTek MT8183 Chromebook tablet, 10.1", Mali-G72 (panfrost), with a
separate keyboard cover. **Definition only** - not built or verified here. Boots via Depthcharge in developer mode (see
`sdk/board/chromebook-common/README.md`). A real build additionally needs the
device firmware blobs (WiFi/BT/GPU) in the rootfs and any not-yet-mainlined
kernel quirks staged in `sdk/board/chromebook-mt8183/patches/`.

## Names

The same tablet answers to several, which is worth writing down because
searching for the wrong one finds nothing:

| Name     | Where it is used                                         |
|----------|----------------------------------------------------------|
| `krane`  | the mainline device trees, and this directory             |
| `kukui`  | the board family (krane, kodama and others share its dtsi) |
| Duet     | Lenovo's name, "IdeaPad Duet Chromebook" / CT-X636        |

## Two panels, one board

Mainline carries `mt8183-kukui-krane-sku176` (BOE) and
`mt8183-kukui-krane-sku0` (AUO). They are the same tablet otherwise, and the
panel is not identifiable from outside the case, so this board builds both and
leaves the choice to Depthcharge at boot rather than splitting into two boards
that a user could not choose between.

## Hardware

Read from the mainline device trees (`mt8183-kukui-krane.dtsi` and the kukui
include), not from a running unit:

- Wifi: Qualcomm QCA6174 on SDIO; bluetooth: the same chip on UART1. Their
  firmware is in the MT8183 family fragment.
- Touchscreen: HID over I2C. Battery and the tablet-mode switch: the ChromeOS
  embedded controller.

## Tablet, not a laptop

Without the keyboard cover there is no keyboard and no trackpad. The shared
session autologs into sway (see `sdk/board/common/rootfs-overlay`), and the
frontend fragments do not ship an on-screen keyboard, so `minimal` gives a
terminal that cannot be typed into until the cover is attached. Serial console
is the way in during bring-up.
