#!/bin/sh
# Check the time adapter against the patched Perry and pinned Media sources.
# Usage: check-coremedia-bridge.sh /path/to/patched/Perry /path/to/Media
set -eu
if [ "$#" -ne 2 ]; then
    echo "usage: $0 PATCHED_PERRY_SOURCE MEDIA_SOURCE" >&2
    exit 2
fi
perry=$(cd "$1" && pwd)
media=$(cd "$2" && pwd)
temporary=$(mktemp -d)
trap 'rm -rf "$temporary"' EXIT HUP INT TERM
mkdir "$temporary/CPerryMedia"
cp "$perry/Sources/CPerryMedia/include/CPerryMedia.h" "$temporary/CPerryMedia/"
printf 'module CPerryMedia { header "CPerryMedia.h" export * }\n' > "$temporary/CPerryMedia/module.modulemap"
case $(uname -s) in
    Darwin) extension=dylib ;;
    *) extension=so ;;
esac
swiftc -emit-library -emit-module -module-name MediaCore \
    "$media"/Sources/MediaCore/*.swift -o "$temporary/libMediaCore.$extension" \
    -emit-module-path "$temporary/MediaCore.swiftmodule"
cat > "$temporary/main.swift" <<'SWIFT'
import CPerryMedia
import MediaCore
func time(_ value: Int64, _ scale: Int32, _ flags: UInt32 = 1, _ epoch: Int64 = 0) -> CMTime {
    CMTime(value: value, timescale: scale, flags: flags, epoch: epoch)
}
let sum = PerryMediaTimeBridge.combine(time(1, 3), time(1, 6), subtracting: false, epoch: 7)
precondition(sum.value == 3 && sum.timescale == 6 && sum.epoch == 7 && sum.flags == 1)
let difference = PerryMediaTimeBridge.combine(time(1, 3), time(1, 6), subtracting: true, epoch: 0)
precondition(difference.value == 1 && difference.timescale == 6)
let rounded = PerryMediaTimeBridge.convert(time(-1, 3, 1, 4), to: 2, method: 6)
precondition(rounded.value == -1 && rounded.timescale == 2 && rounded.flags == 3 && rounded.epoch == 4)
let quickTime = PerryMediaTimeBridge.convert(time(1, 100), to: 1, method: 4)
precondition(quickTime.value == 1 && quickTime.flags == 3)
let multiplied = PerryMediaTimeBridge.multiply(time(3, 4, 1, 8), by: 2)
precondition(multiplied.value == 6 && multiplied.timescale == 4 && multiplied.epoch == 8)
precondition(PerryMediaTimeBridge.native(time(0, 0, 17)).kind == .indefinite)
precondition(PerryMediaTimeBridge.seconds(.nan, timescale: 1).flags == 0)
precondition(PerryMediaTimeBridge.seconds(.infinity, timescale: 1).flags == 5)
precondition(PerryMediaTimeBridge.convert(time(1, 3), to: 1, method: 99).flags == 0)
print("MediaTime bridge smoke checks passed")
SWIFT
swiftc -D PERRY_MEDIA -I "$temporary" -I "$temporary/CPerryMedia" -L "$temporary" -lMediaCore \
    "$perry/Sources/PerryAVFoundation/MediaTimeBridge.swift" "$temporary/main.swift" -o "$temporary/check"
LD_LIBRARY_PATH="$temporary${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
DYLD_LIBRARY_PATH="$temporary${DYLD_LIBRARY_PATH:+:$DYLD_LIBRARY_PATH}" "$temporary/check"
