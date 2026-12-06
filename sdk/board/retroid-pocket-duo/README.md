# Retroid Pocket Duo

Dual-screen handheld on Qualcomm's Eliza SoC (codename "Eliza"), with an Adreno
GPU (freedreno/turnip) and UFS storage. Wi-Fi and Bluetooth are a WCN7750.
**Definition only** - described in the tree but not built or verified here.

The device tree, `qcom/eliza-retroidpocket-rpduo`, is in the vendor's kernel
(branch `retroidpocket/v7.3`), which the family pins; see
`sdk/board/qualcomm-eliza/`. The vendor reports working: touchscreen gamepad,
Wi-Fi and Bluetooth, GPU, video decode/encode, USB-C DisplayPort, UFS, microSD
and the fan. Audio needs the vendor's topology and UCM config, which are not
packaged here, and the GPU's zap shader firmware
(`qcom/eliza/retroidpocket/rpduo/gen71700_zap.mbn`) is not shipped either.

## Building

```sh
./generate-config.sh --device retroid-pocket-duo --profile image
```
