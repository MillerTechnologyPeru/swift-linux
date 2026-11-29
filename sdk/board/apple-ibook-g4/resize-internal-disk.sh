#!/bin/sh
# Run on the iBook from Leopard, locally or over SSH.
set -eu
export LC_ALL=C

case "${1:---preview}" in
    --preview|--apply) mode="${1:---preview}" ;;
    *) echo "Usage: $0 [--preview|--apply]" >&2; exit 2 ;;
esac
if [ "$#" -gt 1 ]; then
    echo "Usage: $0 [--preview|--apply]" >&2
    exit 2
fi

if [ "$(sysctl -n hw.model)" != PowerBook6,7 ]; then
    echo "This procedure targets the PowerBook6,7 iBook G4." >&2
    exit 1
fi

diskutil=/usr/sbin/diskutil
volume_info=$("$diskutil" info /)
disk_layout=$("$diskutil" list /dev/disk0)
if ! printf '%s\n' "$volume_info" | grep -Eq 'Device Identifier:[[:space:]]+disk0s3$' ||
   ! printf '%s\n' "$volume_info" | grep -Eq 'File System:[[:space:]]+Journaled HFS\+$' ||
   ! printf '%s\n' "$volume_info" | grep -Eq 'Internal:[[:space:]]+Yes$' ||
   ! printf '%s\n' "$disk_layout" | grep -q 'Apple_partition_scheme'; then
    echo "Expected Leopard on the internal Apple Partition Map disk at disk0s3." >&2
    exit 1
fi

printf '%s\n' "$disk_layout"
printf '%s\n' "$volume_info" | awk '/SMART Status:/'
"$diskutil" resizeVolume disk0s3 limits

if printf '%s\n' "$disk_layout" | grep -Eq 'SwiftBoot|SwiftRoot'; then
    echo "Found an existing Swift Linux partition. Inspect the disk before proceeding." >&2
    exit 1
fi

set -- resizeVolume disk0s3 40G HFS+ SwiftBoot 128M HFS+ SwiftRoot 10G
printf '\n%s %s\n' "$diskutil" "$*"
if [ "$mode" = --apply ]; then
    "$diskutil" "$@"
    "$diskutil" list /dev/disk0
fi
