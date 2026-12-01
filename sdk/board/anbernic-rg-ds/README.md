# Anbernic RG DS

Rockchip RK3568 / quad Cortex-A55 handheld with a Mali-G52 (panfrost) GPU and
two 640x480 MIPI-DSI panels, one above the other, each with a Goodix GT911
touchscreen. It has two analog sticks, Wi-Fi and Bluetooth (RTL8821CS) and
speakers on AW87391 amplifiers. The device tree, `rk3568-anbernic-rg-ds`, is
not in mainline. It comes from upstream and lives in
`sdk/board/rockchip-rk3566/dts/`. Upstream groups the RK3568-based RG DS with
its RK3566 devices, and so does this tree: the RK3566 family's kernel, patch
sets and U-Boot are shared, see `sdk/board/rockchip-rk3566/`.

## Building

```sh
./generate-config.sh --device anbernic-rg-ds --profile image   # EmulationStation
./generate-config.sh --device anbernic-rg-ds --profile image --frontend minimal
```

or the Build Images workflow with `device: anbernic-rg-ds`. The result is
`images/disk.img`. Write it to a microSD card with `dd` or a flashing tool,
then boot from the card slot. The U-Boot here tries the SD card before the
eMMC.

## Status

**Not yet booted.** Kernel and bootloader follow upstream, which supports this
device (see `sdk/board/rockchip-rk3566/patches/README.md`):

- Linux 7.2.11 with upstream's RK3566 patch sets and kernel config.
  Upstream's RG DS device trees are synced to its latest `next` commit,
  `1f45841`, which adds two fixes over the family's sync:
  - a 1.5 A charge-current limit (the earlier tree said 10 A);
  - recalibrated stick ranges.
- The panels are driven by upstream's generic DSI panel driver
  (`patches-generic-dsi/`). Mainline has no driver for them, so without it
  neither screen lights up.
- U-Boot is the same mainline v2026.01 build (Quartz64-A configuration) as on
  the X55. Upstream boots the RG DS the same way: its "Specific" U-Boot, not
  the RGxx3 board code.

Debug serial is UART2 at 1,500,000 baud (`console=ttyS2`).

What only the device can confirm:

- **Both panels.** The init sequences are upstream's, untested with this
  kernel.
- **Two screens under Sway.** Sway lays the outputs out side by side.
  EmulationStation draws on one of them, and nothing maps either touchscreen
  to its own panel yet. Upstream does that with a libinput calibration matrix
  per I2C bus (`fe5c0000` and `fe5e0000`). Under Sway, an `input ...
  map_to_output` line per touchscreen is the equivalent, once the output
  names are known.
- **Touch focus in EmulationStation.** Upstream turns on EmulationStation's
  `BackgroundJoystickInput` on this device. A tap on the empty second screen
  takes keyboard focus away from EmulationStation, and SDL then ignores the
  pad.
- **Controls.** The sticks go through an ADC mux (`io-channel-mux`). The
  buttons are split across several `gpio-keys` and `adc-keys` nodes, so the
  kernel registers more than one input device, as on the X55.

Not carried over from upstream:

- **The IMU** (ICM-42607P): the device tree declares it, but the
  `inv_icm42607` driver only exists in upstream's 7.3 kernel, so on 7.2.11 it
  binds nothing.
- **Upstream's per-device scripts**: the battery LED daemon, the RetroArch
  hotkey mapping and the audio path settings. They are built on upstream's
  own settings framework.

The RG DS Plus has its own device tree in the same directory
(`rk3568-anbernic-rg-ds-plus`) but no board here yet.
