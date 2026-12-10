# Out-of-tree device trees (Qualcomm SC7280 / Kodiak laptops)

Device trees for machines whose DTS is not in the kernel being built. Buildroot
copies this directory over `arch/arm64/boot/dts/` via
`BR2_LINUX_KERNEL_CUSTOM_DTS_DIR` and compiles every `.dts` it finds.

They sit in the `qcom/` vendor subdirectory, and a board names its device tree
as `qcom/<name>` in `BR2_LINUX_KERNEL_INTREE_DTS_NAME`.

These machines ship ACPI and no device tree, so a tree here is written from
the machine's own ACPI tables and has to be handed to the kernel by the
bootloader (GRUB's `devicetree` command).
