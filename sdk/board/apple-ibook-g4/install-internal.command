#!/bin/sh
# Install a Swift Linux build to the iBook's internal disk, from Mac OS X.
#
# Put this script in a folder with the build's kernel and root image -
# zImage (or zImage.pmac, as Buildroot names it) and rootfs.erofs - and run
# it, or double-click it in the Finder. It asks for an administrator
# password, then:
#
#   1. finds the Linux boot volume: an HFS(+) volume whose BootX carries
#      the boot line (named LinuxBoot or SwiftBoot unless BOOT_VOLUME says
#      otherwise; see resize-internal-disk.sh and README.md),
#   2. reads root=/dev/sdaN from that boot line, and writes rootfs.erofs to
#      disk0sN, the partition Linux will mount - Apple partition maps number
#      partitions the same way in both systems,
#   3. replaces the kernel on the boot volume, keeping the previous one as
#      zImage.previous,
#
# and reads both back to check them against the files it was given. BootX,
# the boot line and the data partition are left as they are.
#
# It refuses to write to the volume Mac OS X is running from, to the boot
# volume itself, to a partition on another disk, or to a partition smaller
# than the image. Pass --dry-run to see what it would do and write nothing.
#
# Environment: BOOT_VOLUME=<name> picks the boot volume by name.
set -eu
cd "$(dirname "$0")"

DRY_RUN=no
case "${1:-}" in
--dry-run) DRY_RUN=yes ;;
'') ;;
*) echo "usage: $0 [--dry-run]" >&2; exit 2 ;;
esac

# Re-run as root, logging to install.log beside the images. A dry run only
# reads, and runs as whoever started it.
if [ "$(id -u)" -ne 0 ] && [ "$DRY_RUN" = no ]; then
	/usr/bin/sudo -v
	if /usr/bin/sudo env BOOT_VOLUME="${BOOT_VOLUME:-}" /bin/sh "$PWD/$(basename "$0")" ${1+"$@"} 2>&1 |
		/usr/bin/tee install.log; then
		grep -q '^Installed and verified' install.log && exit 0
	fi
	echo 'Install did not complete; see install.log.' >&2
	exit 1
fi

fail() { echo "install: $*" >&2; exit 1; }
sha1() { /usr/bin/openssl dgst -sha1 "$1" | /usr/bin/awk '{print $NF}'; }
diskutil=/usr/sbin/diskutil

# The build's files.
if [ -f zImage ]; then KERNEL=zImage
elif [ -f zImage.pmac ]; then KERNEL=zImage.pmac
else fail 'no zImage or zImage.pmac beside this script'
fi
[ -f rootfs.erofs ] || fail 'no rootfs.erofs beside this script'
ROOT_BYTES=$(/usr/bin/stat -f %z rootfs.erofs)
[ $((ROOT_BYTES % 4096)) -eq 0 ] || fail 'rootfs.erofs is not a whole number of 4 KiB blocks'
ROOT_BLOCKS=$((ROOT_BYTES / 4096))
echo "Hashing the build..."
KERNEL_SHA1=$(sha1 "$KERNEL")
ROOT_SHA1=$(sha1 rootfs.erofs)
echo "  $KERNEL       $KERNEL_SHA1"
echo "  rootfs.erofs $ROOT_SHA1 ($ROOT_BLOCKS blocks)"

# The boot volume: by name, mounting it if it is not.
volume_device() { # name -> diskNsM, or nothing
	"$diskutil" list | /usr/bin/awk -v n="$1" '
		$0 ~ /Apple_HFS/ && index($0, " " n " ") { print $NF; exit }'
}
BOOT_PART=
if [ -n "${BOOT_VOLUME:-}" ]; then
	BOOT_PART=$(volume_device "$BOOT_VOLUME")
else
	for name in LinuxBoot SwiftBoot; do
		BOOT_PART=$(volume_device "$name")
		[ -n "$BOOT_PART" ] && break
	done
fi
[ -n "$BOOT_PART" ] || fail "no boot volume named ${BOOT_VOLUME:-LinuxBoot or SwiftBoot} (diskutil list)"
mounted_here=no
BOOT_MNT=$(/sbin/mount | /usr/bin/awk -v d="/dev/$BOOT_PART" '$1 == d { print $3; exit }')
if [ -z "$BOOT_MNT" ]; then
	"$diskutil" mount "$BOOT_PART" >/dev/null
	mounted_here=yes
	BOOT_MNT=$(/sbin/mount | /usr/bin/awk -v d="/dev/$BOOT_PART" '$1 == d { print $3; exit }')
fi
cleanup() {
	if [ "$mounted_here" = yes ]; then "$diskutil" unmount "$BOOT_PART" >/dev/null || true; fi
}
trap cleanup EXIT
[ -n "$BOOT_MNT" ] && [ -f "$BOOT_MNT/BootX" ] || fail "no BootX on $BOOT_PART"
echo "Boot volume: $BOOT_PART at $BOOT_MNT"

# The root partition: where the boot line says Linux mounts its root.
ROOT_DEV=$(/usr/bin/sed -n 's/.*root=\/dev\/sda\([0-9][0-9]*\).*/\1/p' "$BOOT_MNT/BootX" | /usr/bin/head -1)
[ -n "$ROOT_DEV" ] || fail "no root=/dev/sdaN in $BOOT_MNT/BootX"
DISK=${BOOT_PART%s*}
ROOT_PART=${DISK}s$ROOT_DEV
echo "Root partition: $ROOT_PART (root=/dev/sda$ROOT_DEV in BootX)"

[ "$ROOT_PART" != "$BOOT_PART" ] || fail 'the boot line names the boot volume as root'
MAC_ROOT=$(/sbin/mount | /usr/bin/awk '$3 == "/" { sub("/dev/", "", $1); print $1; exit }')
[ "$ROOT_PART" != "$MAC_ROOT" ] || fail "$ROOT_PART is the volume Mac OS X is running from"
"$diskutil" info "$ROOT_PART" >/dev/null 2>&1 || fail "$ROOT_PART does not exist"
PART_BYTES=$("$diskutil" info "$ROOT_PART" | /usr/bin/sed -n 's/.*Total Size:.*(\([0-9][0-9]*\) B).*/\1/p' | /usr/bin/head -1)
[ -n "$PART_BYTES" ] || fail "cannot read the size of $ROOT_PART"
[ "$ROOT_BYTES" -le "$PART_BYTES" ] || fail "rootfs.erofs ($ROOT_BYTES bytes) is larger than $ROOT_PART ($PART_BYTES bytes)"
echo "  $ROOT_BYTES of $PART_BYTES bytes"

if [ "$DRY_RUN" = yes ]; then
	echo "Dry run: would write rootfs.erofs to /dev/r$ROOT_PART and $KERNEL to $BOOT_MNT/zImage."
	exit 0
fi

# Mac OS X mounts a placeholder volume there before the first install.
if /sbin/mount | /usr/bin/grep -q "^/dev/$ROOT_PART "; then
	"$diskutil" unmount "$ROOT_PART" >/dev/null || fail "cannot unmount $ROOT_PART"
fi

# The kernel goes up first under a new name, so a failure leaves the old
# kernel bootable.
/usr/bin/install -m 0644 "$KERNEL" "$BOOT_MNT/zImage.new"
[ "$(sha1 "$BOOT_MNT/zImage.new")" = "$KERNEL_SHA1" ] || fail 'kernel copy does not match'

disk_hash() {
	/bin/dd if=/dev/r$ROOT_PART bs=4096 count=$ROOT_BLOCKS 2>/dev/null |
		/usr/bin/openssl dgst -sha1 | /usr/bin/awk '{print $NF}'
}
if [ "$(disk_hash)" = "$ROOT_SHA1" ]; then
	echo "$ROOT_PART already holds this root image."
else
	echo "Writing rootfs.erofs to /dev/r$ROOT_PART..."
	/bin/dd if=rootfs.erofs of=/dev/r$ROOT_PART bs=1m
	/bin/sync
	[ "$(disk_hash)" = "$ROOT_SHA1" ] || fail "$ROOT_PART does not match rootfs.erofs after writing"
fi

if [ -f "$BOOT_MNT/zImage" ]; then mv -f "$BOOT_MNT/zImage" "$BOOT_MNT/zImage.previous"; fi
mv "$BOOT_MNT/zImage.new" "$BOOT_MNT/zImage"
/bin/sync
[ "$(sha1 "$BOOT_MNT/zImage")" = "$KERNEL_SHA1" ] || fail 'kernel on the boot volume does not match'

cleanup
trap - EXIT
echo "Installed and verified: kernel $KERNEL_SHA1, root $ROOT_SHA1 on $ROOT_PART."
