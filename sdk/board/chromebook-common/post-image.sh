#!/bin/sh
# Chromebook post-image: pack the kernel + device tree into a signed ChromeOS
# kernel partition and assemble an A/B disk image Depthcharge can boot.
#
# DEFINITION ONLY - not verified on hardware. Layout (sectors), following the
# ChromeOS convention: KERN-A @ 8192, KERN-B @ 73728 (32 MiB each, ChromeOS
# kernel GUID), then a rootfs per slot from 139264 so updates have a target. Slot attributes: A priority 10 / tries 2 /
# successful; B priority 5 / tries 2. Root is found via
# root=PARTUUID=%U/PARTNROFF=N (Depthcharge substitutes %U).
set -e
BOARD_DIR="$(dirname "$0")"
# Every device tree the board names: one board can span several revisions
# and SKUs, each with its own tree.
DTS_NAMES="$(sed -n 's/^BR2_LINUX_KERNEL_INTREE_DTS_NAME="\(.*\)"$/\1/p' "${BR2_CONFIG}")"
# 64-bit boards boot an Image, 32-bit ones (RK3288 veyron) a zImage. A zImage
# decompresses itself, so the FIT carries it as it is.
if grep -q '^BR2_arm=y' "${BR2_CONFIG}"; then
	KARCH=arm; IMG="${BINARIES_DIR}/zImage"
else
	KARCH=arm64; IMG="${BINARIES_DIR}/Image"
fi
OUT="${BINARIES_DIR}/chromebook.img"
KEYS="${HOST_DIR}/share/vboot/devkeys"

DTBS=""
for name in ${DTS_NAMES}; do
	dtb="$(basename "${name}").dtb"
	[ -f "${BINARIES_DIR}/${dtb}" ] || { echo "post-image: ${dtb} missing; skipping pack"; exit 0; }
	DTBS="${DTBS} ${dtb}"
done
[ -f "$IMG" ] && [ -n "$DTBS" ] || { echo "post-image: kernel or dtb missing; skipping pack"; exit 0; }

# 1. FIT image: kernel_noload, and a configuration for each device tree.
#    Depthcharge boots the configuration whose tree's compatible matches the
#    board's revision and SKU most closely, so one image boots every unit.
if [ "$KARCH" = arm ]; then
	KIMG=zImage; COMP=none
elif command -v lz4 >/dev/null 2>&1; then
	lz4 -z --best -f "$IMG" "${BINARIES_DIR}/Image.lz4"; KIMG=Image.lz4; COMP=lz4
else
	gzip -9 -kf "$IMG"; KIMG=Image.gz; COMP=gzip
fi
{
	echo '/dts-v1/;'
	echo '/ {'
	echo '	images {'
	echo '		kernel-1 {'
	echo "			data = /incbin/(\"${KIMG}\");"
	echo '			type = "kernel_noload"; arch = "'"$KARCH"'"; os = "linux";'
	echo "			compression = \"${COMP}\"; load = <0>; entry = <0>;"
	echo '		};'
	n=0
	for dtb in ${DTBS}; do
		n=$((n + 1))
		echo "		fdt-${n} {"
		echo "			data = /incbin/(\"${dtb}\");"
		echo '			type = "flat_dt"; arch = "'"$KARCH"'"; compression = "none";'
		echo '		};'
	done
	echo '	};'
	echo '	configurations {'
	echo '		default = "conf-1";'
	n=0
	for dtb in ${DTBS}; do
		n=$((n + 1))
		echo "		conf-${n} { kernel = \"kernel-1\"; fdt = \"fdt-${n}\"; };"
	done
	echo '	};'
	echo '};'
} > "${BINARIES_DIR}/kernel.its"
# A FIT image is a flattened device tree, and the .its above is its source, so
# dtc compiles it directly - /incbin/ pulls the kernel and dtb in. mkimage is
# the usual way to do this but cannot here: Buildroot's host build of it ends
# up with neither the dtc path it shells out to (CONFIG_MKIMAGE_DTC_PATH, so
# it runs the options as a command and the shell reports "-I: not found") nor
# any hash algorithm, and it rejects even a FIT it has just written itself.
# Nothing of value is lost. mkimage would only add hash values inside the FIT,
# and this image's integrity comes from the vboot signature futility puts over
# the whole kernel partition below, which is what Depthcharge actually checks.
( cd "${BINARIES_DIR}" && "${HOST_DIR}/bin/dtc" -I dts -O dtb -p 2048 \
	-o vmlinux.uimg kernel.its 2>/dev/null )

# 2. Sign for both slots. PARTNROFF counts partitions FROM THE KERNEL
#    PARTITION THAT BOOTED, so both slots use 2: KERN-A(1)+2 = ROOT-A(3),
#    KERN-B(2)+2 = ROOT-B(4). B used to say 1, which resolved to
#    partition 3 - slot B's kernel booted slot A's rootfs, so a RAUC
#    update that wrote ROOT-B and raised KERN-B came up running the old
#    userland under the new kernel.
dd if=/dev/zero of="${BINARIES_DIR}/bootloader.bin" bs=512 count=1 2>/dev/null
for slot in A B; do
	off=2
	echo "console=tty1 rootwait rw root=PARTUUID=%U/PARTNROFF=$off" > "${BINARIES_DIR}/cmdline.$slot"
	"${HOST_DIR}/bin/futility" vbutil_kernel --pack "${BINARIES_DIR}/vmlinux.kpart.$slot" \
		--version 1 --vmlinuz "${BINARIES_DIR}/vmlinux.uimg" --arch arm \
		--keyblock "$KEYS/kernel.keyblock" --signprivate "$KEYS/kernel_data_key.vbprivk" \
		--config "${BINARIES_DIR}/cmdline.$slot" --bootloader "${BINARIES_DIR}/bootloader.bin"
done

# 3. A/B disk: GPT via sgdisk, ChromeOS kernel partitions + attributes via cgpt.
ROOTFS="${BINARIES_DIR}/rootfs.erofs"
# EROFS's own size is the compressed content, not a round number, and each
# slot has to have room for a future RAUC update whose rootfs grew past
# today's - so the slot is a floor (3 GiB, or ROOT_FLOOR_MIB from a board's own post-image), not just "however big this build
# happens to be". Unlike the x86_64/arm64 UEFI images, which carry a fixed
# slot size in genimage.cfg, this grows past the floor when the rootfs is
# bigger, so a large frontend cannot overflow it - it just loses the spare
# headroom. Actual usage is often far less; the rest is unwritten sectors,
# not bytes actually spent.
ROOTFS_SECTORS=$(( ($(stat -c%s "$ROOTFS") + 511) / 512 ))
FLOOR_SECTORS=$(( ${ROOT_FLOOR_MIB:-3072} * 2048 )) # 3 GiB unless the board says less
if [ "$ROOTFS_SECTORS" -gt "$FLOOR_SECTORS" ]; then
	ROOT_SECTORS="$ROOTFS_SECTORS"
else
	ROOT_SECTORS="$FLOOR_SECTORS"
fi
TOTAL=$(( 139264 + 2 * ROOT_SECTORS + 2048 ))
rm -f "$OUT"; truncate -s $(( TOTAL * 512 )) "$OUT"
"${HOST_DIR}/sbin/sgdisk" -o "$OUT" >/dev/null
CGPT="${HOST_DIR}/bin/cgpt"
"$CGPT" add -i 1 -t kernel -b 8192  -s 65536 -l KERN-A -S 1 -T 2 -P 10 "$OUT"
"$CGPT" add -i 2 -t kernel -b 73728 -s 65536 -l KERN-B -S 0 -T 2 -P 5  "$OUT"
"$CGPT" add -i 3 -t data   -b 139264 -s "$ROOT_SECTORS" -l ROOT-A "$OUT"
# Slot B's rootfs, so RAUC has somewhere to install an update. It starts empty;
# the firmware only reaches it once RAUC has written it and raised KERN-B.
"$CGPT" add -i 4 -t data   -b $(( 139264 + ROOT_SECTORS )) -s "$ROOT_SECTORS" -l ROOT-B "$OUT"
dd if="${BINARIES_DIR}/vmlinux.kpart.A" of="$OUT" bs=512 seek=8192  conv=notrunc 2>/dev/null
dd if="${BINARIES_DIR}/vmlinux.kpart.B" of="$OUT" bs=512 seek=73728 conv=notrunc 2>/dev/null
dd if="$ROOTFS" of="$OUT" bs=512 seek=139264 conv=notrunc 2>/dev/null
echo "post-image: ${OUT} (Depthcharge A/B, devkey-signed)"
sh "${BOARD_DIR}/../common/post-image-finalize.sh" "${BINARIES_DIR}" \
	"$(basename "$(dirname "${BR2_CONFIG}")")" 2>/dev/null || true

# A signed update bundle, when a signing key is given.
sh "${BOARD_DIR}/../common/make-bundle.sh" "${BINARIES_DIR}" \
	"$(basename "$(dirname "${BR2_CONFIG}")")"
