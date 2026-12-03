# Anbernic RG DS Plus

The RG DS (see `../anbernic-rg-ds/README.md`) with more memory and an AW88166
speaker amplifier: Rockchip RK3568 / quad Cortex-A55, Mali-G52 (panfrost),
two 640x480 MIPI-DSI touchscreen panels. Its device tree,
`rk3568-anbernic-rg-ds-plus`, comes from upstream and lives in
`sdk/board/rockchip-rk3566/dts/`. Everything else is the RG DS's: the RK3566
family's kernel, patch sets, U-Boot and A/B card layout, and the RG DS's
rootfs overlay (two screens under Sway, touchscreen mapping,
EmulationStation's pad input). InputPlumber has its own device file,
`02-rg-ds-plus.yaml`.

## Building

```sh
./generate-config.sh --device anbernic-rg-ds-plus --profile image
```

or the Build Images workflow with `device: anbernic-rg-ds-plus`.

## Status

**Not yet booted.** Everything the RG DS's README lists as unconfirmed
applies here too. Not carried over from upstream: the AW88166 amplifier's
ALSA UCM profile, so the speakers may need their mixer path set by hand.
