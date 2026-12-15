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

# Passwords, kept on the data partition. /etc/shadow is a symlink to
# /run/shadow, which S15data points at /data/lib/shadow - or, when /data cannot
# be mounted, makes a copy of the image's own, so a console login still works.
# The image's shadow, with the accounts mkusers has just added, moves to
# /usr/share/swift-linux/shadow: S15data seeds the kept copy from it, and adds
# the accounts a newer image brings. Once /usr/libexec/etc-on-data has made /etc
# writable, /etc/shadow is a file there instead, and /data/lib/shadow its copy.
if [ -f "${TARGET_DIR}/etc/shadow" ] && [ ! -L "${TARGET_DIR}/etc/shadow" ]; then
	mkdir -p "${TARGET_DIR}/usr/share/swift-linux"
	mv "${TARGET_DIR}/etc/shadow" "${TARGET_DIR}/usr/share/swift-linux/shadow"
	chmod 0600 "${TARGET_DIR}/usr/share/swift-linux/shadow"
	ln -s /run/shadow "${TARGET_DIR}/etc/shadow"
fi
# passwd is BusyBox's, which writes through those symlinks to the real file.
# shadow-utils' - installed for podman's newuidmap - writes its temporary and
# lock files beside /etc/shadow, which fails where /etc has stayed read-only.
# BusyBox is not setuid, so a password is changed as root: sudo passwd user.
if [ -x "${TARGET_DIR}/bin/busybox" ]; then
	ln -sf /bin/busybox "${TARGET_DIR}/usr/bin/passwd"
fi

# The time zone, kept on the data partition: /etc/localtime and /etc/timezone
# are symlinks into /data/lib, which S15data seeds with the image's own zone,
# recorded here as /usr/share/swift-linux/timezone. Before /data is mounted
# they dangle, which the C library reads as UTC. To change it:
#   ln -sf /usr/share/zoneinfo/America/Lima /data/lib/localtime
#   echo America/Lima > /data/lib/timezone
if [ ! -L "${TARGET_DIR}/etc/timezone" ] || [ ! -f "${TARGET_DIR}/usr/share/swift-linux/timezone" ]; then
	mkdir -p "${TARGET_DIR}/usr/share/swift-linux"
	zone=$(cat "${TARGET_DIR}/etc/timezone" 2>/dev/null || true)
	[ -n "${zone}" ] || zone=Etc/UTC
	echo "${zone}" > "${TARGET_DIR}/usr/share/swift-linux/timezone"
	rm -f "${TARGET_DIR}/etc/localtime" "${TARGET_DIR}/etc/timezone"
	ln -s /data/lib/localtime "${TARGET_DIR}/etc/localtime"
	ln -s /data/lib/timezone "${TARGET_DIR}/etc/timezone"
fi

# The X.org server, where a board ships one (apple-ibook-g4-r200), runs as
# root: without logind to hand it the GPU and the input devices, it opens
# them itself. Set here, under fakeroot, where the file is root's.
if [ -f "${TARGET_DIR}/usr/bin/Xorg" ] && [ ! -L "${TARGET_DIR}/usr/bin/Xorg" ]; then
	chown 0:0 "${TARGET_DIR}/usr/bin/Xorg"
	chmod 4755 "${TARGET_DIR}/usr/bin/Xorg"
fi

# PAM's password helper. A program that checks a password without being root
# - a lock screen, which runs as the user it locked - has pam_unix run
# unix_chkpwd to read /etc/shadow for it, and that only works setuid root.
# Buildroot installs it 0755, so every password failed ("check pass; user
# unknown") and a locked session could not be unlocked.
if [ -f "${TARGET_DIR}/usr/sbin/unix_chkpwd" ]; then
	chown 0:0 "${TARGET_DIR}/usr/sbin/unix_chkpwd"
	chmod 4755 "${TARGET_DIR}/usr/sbin/unix_chkpwd"
fi
