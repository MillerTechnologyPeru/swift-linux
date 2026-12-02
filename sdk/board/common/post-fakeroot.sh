#!/bin/sh
# Shared changes to the rootfs as it goes into the image. These run on the
# image's own copy of the target directory, so they suit changes that must not
# be left in target/ for the next build.
set -e
TARGET_DIR="$1"

# The hostname and its hosts entry, which S16hostname writes to /run at boot:
# the rootfs is read-only. Buildroot rewrites /etc/hostname and /etc/hosts in
# target/ on every build, so as symlinks there they would be written through,
# to the build machine's own /run.
rm -f "${TARGET_DIR}/etc/hostname" "${TARGET_DIR}/etc/hosts"
ln -s /run/hostname "${TARGET_DIR}/etc/hostname"
ln -s /run/hosts "${TARGET_DIR}/etc/hosts"
