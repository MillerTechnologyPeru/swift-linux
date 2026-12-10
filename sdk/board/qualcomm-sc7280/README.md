# Qualcomm SC7280 (Kodiak) Windows-on-Arm laptops

Family for laptops built on the SC7280 / Kodiak SoC: Adreno 643, four Cortex-A78
and four Cortex-A55 cores. **Definition only** - described here but not built,
and not run on hardware yet.

## Identifying the SoC

Marketing names for this silicon vary ("Snapdragon C" C1-10-100 on the HP
OmniBook 3 16; the Windows drivers call the platform "8270"). It was matched to
Kodiak from the machine's own DSDT: the register bases and GIC interrupt
numbers of the UFS, SD, QUP I2C/UART, USB and pin controllers equal those in
the kernel's `kodiak.dtsi` (for example the second SD controller at
`0x08804000` on SPI 207, the pin controller at `0x0f100000` on SPI 208).

## Boot

The firmware is UEFI with ACPI, so these boards take the standard UEFI path
(`sdk/defconfig/boot/uefi-ab.config`): a GRUB arm64-efi payload on the ESP. The
kernel gets a device tree from the image via GRUB's `devicetree` command,
because the firmware provides none. Secure Boot must be off for an unsigned
GRUB to start.

## What is not done

- A real device tree. `dts/qcom/` carries only a skeleton that compiles and
  describes the SoC; memory carveouts, regulators, GPIO numbering, display and
  the PCIe layout are still to be read out of the ACPI tables.
- Firmware. The audio and compute DSP images and the GPU microcode are
  OEM-signed and come from the machine's own Windows driver store, never from
  this repository; the Wi-Fi and Bluetooth firmware may come from
  `linux-firmware` (the `ath12k` driver knows the PCI ID in current kernels).
- Battery, lid and AC status: those are ACPI devices behind the embedded
  controller, which a device-tree boot has no driver for.
- The kernel fragment has not been merged into a real kernel config; lines
  with unmet dependencies are dropped silently, so check it before trusting it.
