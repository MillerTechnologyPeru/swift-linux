#!/bin/sh
# RK3288 Chromebooks pack their image like every Chromebook, with a smaller
# root slot: 1 GiB, where the others reserve 3. The slot grows past that when a
# rootfs needs more, so a large frontend cannot overflow it.
ROOT_FLOOR_MIB=1024
export ROOT_FLOOR_MIB
exec sh "$(dirname "$0")/../chromebook-common/post-image.sh" "$@"
