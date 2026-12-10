# HP OmniBook 3 Laptop 16-ct0xxx

16" 1920x1200 Windows-on-Arm laptop on the Qualcomm "Snapdragon C" C1-10-100
(SC7280 / Kodiak class). **Definition only** - not built or verified here. The
shared SoC options live in `sdk/board/qualcomm-sc7280/`.

Read from the machine (Windows): AMI UEFI F.03 with ACPI, baseboard `8FD0`,
8 cores at up to 3.0 GHz, Adreno GPU, Qualcomm FastConnect C6700 Wi-Fi 6E and
Bluetooth, an AUO eDP panel, an ELAN I2C-HID touchpad, an I2C-HID keyboard
behind the embedded controller, a USB camera behind a Realtek hub, two xHCI
controllers with USB-C (UCSI), and an NVMe SSD over PCIe on the unit tested
(other SKUs list UFS storage).

The device tree is a skeleton (`dts/qcom/sc7280-hp-omnibook-3-16.dts` in the
family directory); see the family README for what is missing.
