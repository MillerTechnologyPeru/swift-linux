#!/bin/sh
# Shared (arch/board independent) post-build tweaks.
set -e
TARGET_DIR="$1"

# /etc/inittab (busybox pid 1 handing over to OpenRC, tty1 autologin, no rw
# remount of /) is owned by the rootfs overlay now - nothing to edit here.

# The rootfs is mounted read-only, so DHCP cannot rewrite /etc/resolv.conf.
# Point it at the /tmp tmpfs instead.
if [ ! -L "${TARGET_DIR}/etc/resolv.conf" ]; then
	rm -f "${TARGET_DIR}/etc/resolv.conf"
	ln -s /tmp/resolv.conf "${TARGET_DIR}/etc/resolv.conf"
fi

# Remove files from earlier layouts. The rootfs overlay only adds files, so
# anything renamed or replaced would otherwise linger in an incremental build.
rm -f "${TARGET_DIR}/etc/init.d/S05data"
# sudoers.d's files are numbered now, so that the helpers' NOPASSWD rule is
# read after %wheel's and wins.
rm -f "${TARGET_DIR}/etc/sudoers.d/wheel" "${TARGET_DIR}/etc/sudoers.d/es-platform"
# Pre-OpenRC eudev installed S10udevd; under OpenRC udev is started from the
# sysinit runlevel instead, and a lingering S10udevd would start a second
# udevd from sysv-rcs.
rm -f "${TARGET_DIR}/etc/init.d/S10udevd"
rm -f "${TARGET_DIR}/usr/bin/weston-session" \
      "${TARGET_DIR}/etc/profile.d/weston.sh"
rm -rf "${TARGET_DIR}/etc/xdg/weston"
# Weston was replaced by sway. Buildroot leaves the files of a deselected
# package in an incremental target/, so drop them explicitly.
rm -rf "${TARGET_DIR}"/usr/bin/weston*
rm -rf "${TARGET_DIR}/usr/lib/weston" "${TARGET_DIR}/usr/share/weston"
# libweston-<abi> is a directory, so this must be rm -rf, not rm -f.
rm -rf "${TARGET_DIR}"/usr/lib/libweston*

# Buildroot's luajit package symlinks /usr/bin/lua to itself; luajit-embed
# (which replaced it, see ports/package/libs/luajit-embed) does not, because
# lua 5.4 owns that name. An incremental target/ keeps the old symlink,
# where it shadows the real interpreter - so drop it and let lua reinstall
# its own binary.
if [ -L "${TARGET_DIR}/usr/bin/lua" ]; then
	rm -f "${TARGET_DIR}/usr/bin/lua"
fi

# Board metadata, Cadmium-style: one sourceable KEY=VALUE file per board
# (see util/gen-boardinfo.py), installed as a full tree so tooling on the
# image can identify any device this distribution supports - the
# installer, and anything that wants to match a running device against
# /proc/device-tree/compatible. /usr/share/boardinfo/current names the
# board this image was BUILT for, recovered from the board overlay path
# in the Buildroot configuration.
BOARDS_SRC="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "${TARGET_DIR}/usr/share/boardinfo"
for bi in "${BOARDS_SRC}"/*/boardinfo; do
	[ -f "${bi}" ] || continue
	bname="$(basename "$(dirname "${bi}")")"
	install -m 0644 "${bi}" "${TARGET_DIR}/usr/share/boardinfo/${bname}"
done
if [ -n "${BR2_CONFIG}" ] && [ -f "${BR2_CONFIG}" ]; then
	cur=$(sed -n 's|.*sdk/board/\([a-z0-9._-]*\)/rootfs-overlay.*|\1|p' "${BR2_CONFIG}" | 		grep -v '^common$' | head -1)
	if [ -n "${cur}" ] && [ -f "${TARGET_DIR}/usr/share/boardinfo/${cur}" ]; then
		ln -sf "${cur}" "${TARGET_DIR}/usr/share/boardinfo/current"
	fi
fi

# Mountpoints for the state that S15data bind-mounts off the data partition.
# The rootfs is read-only, so they have to exist in the image (BlueZ ships
# /var/lib/bluetooth itself; NetworkManager does not create its directory).
mkdir -p "${TARGET_DIR}/var/lib/bluetooth" \
         "${TARGET_DIR}/var/lib/NetworkManager" \
         "${TARGET_DIR}/var/lib/flatpak"
chmod 0700 "${TARGET_DIR}/var/lib/bluetooth" \
           "${TARGET_DIR}/var/lib/NetworkManager"

# Apps installed while the system runs (`linux-app install --system`) go in
# /var/lib/linux-app, which LinuxAppRuntime's runner searches. The rootfs is
# read-only, so it links to /data/apps: the folder of apps on the data
# partition, which S15data creates and fills with shortcuts to the image's
# own apps in /usr/lib/linux-app.
if [ ! -L "${TARGET_DIR}/var/lib/linux-app" ]; then
	rm -rf "${TARGET_DIR}/var/lib/linux-app"
	ln -s /data/apps "${TARGET_DIR}/var/lib/linux-app"
fi

# PortMaster moved from the Tools group to the seeded Apps entries (the
# app managers live together there); the package no longer installs this,
# but an incremental target/ keeps the old copy.
rm -f "${TARGET_DIR}/usr/share/es-tools/PortMaster.sh"

# Remove files from earlier layouts: ConnMan was replaced by
# NetworkManager, and Buildroot leaves a deselected package's files in an
# incremental target/.
rm -rf "${TARGET_DIR}/var/lib/connman" \
       "${TARGET_DIR}/etc/init.d/S45connman" \
       "${TARGET_DIR}/usr/sbin/connmand" \
       "${TARGET_DIR}/usr/bin/connmanctl"

# OpenRC's mtab service only tries to (re)create the /etc/mtab symlink,
# which the image already ships; on the read-only rootfs the attempt just
# prints "/etc is not writable" at every boot. Drop it from the boot
# runlevel - the symlink is baked in.
rm -f "${TARGET_DIR}/etc/runlevels/boot/mtab"

# Two gettys at most: tty1's autologin, and the configured port's (a serial
# console on the boards that have one). Buildroot links agetty.<port> into
# the default runlevel and never unlinks one from an earlier configuration,
# so a persistent tree whose port changed keeps starting the old getty too.
# The handhelds' tty0, a getty on whichever VT is in front, hung up tty1's
# autologin session as it started its frontend and left a login prompt.
getty_port=$(sed -n 's/^BR2_TARGET_GENERIC_GETTY_PORT="\(.*\)"$/\1/p' "${BR2_CONFIG}" 2>/dev/null)
if [ -n "${getty_port}" ]; then
	for link in "${TARGET_DIR}"/etc/runlevels/default/agetty.*; do
		[ -e "${link}" ] || [ -L "${link}" ] || continue
		case "${link##*/}" in
			agetty.tty1 | "agetty.${getty_port}") ;;
			*) rm -f "${link}" ;;
		esac
	done
fi

# With a display manager, its greeter owns tty1 and the getty there must not
# start. S90greetd and S90gdm stopping it is too early: they run inside
# sysv-rcs, and OpenRC's agetty is "after *", so the getty starts after them
# and takes the VT back - the greeter's compositor gets no display, and tty1
# shows a login prompt over its log. Leave the getty out of the runlevel
# instead; those scripts start it themselves when the greeter stands down.
if [ -x "${TARGET_DIR}/usr/bin/greetd" ] || [ -x "${TARGET_DIR}/usr/sbin/gdm" ]; then
	rm -f "${TARGET_DIR}/etc/runlevels/default/agetty.tty1"
fi

# OpenRC mounts the unified cgroup2 hierarchy on /sys/fs/cgroup during
# sysinit, so the cgroupfs service Buildroot installs for non-systemd
# inits (S30cgroupfs2, from the podman selection) always fails with
# "Device or resource busy". Redundant here - remove it.
rm -f "${TARGET_DIR}/etc/init.d/S30cgroupfs2"

# OpenRC's seedrng service runs in the boot runlevel, before S15data mounts
# the data partition, so its only writable target does not exist yet and it
# fails with "Unable to create seed directory: Read-only file system" on
# every boot. S16seedrng does the same job afterwards against /data, where
# the seed can actually persist - drop the boot-runlevel copy.
rm -f "${TARGET_DIR}/etc/runlevels/boot/seedrng"

# Homebrew (brew-setup, the brew that runs it first, and its Tools entry)
# only where it builds packages: arm64 and x86_64.
if ! grep -qE '^BR2_(aarch64|x86_64)=y$' "${BR2_CONFIG}" 2>/dev/null; then
	rm -f "${TARGET_DIR}/usr/bin/brew-setup" \
		"${TARGET_DIR}/usr/bin/brew" \
		"${TARGET_DIR}/usr/share/es-tools/Install Homebrew.sh" \
		"${TARGET_DIR}/etc/profile.d/brew.sh"
fi

# PipeWire's ALSA configuration - the default PCM and mixer routed through it -
# installs in /usr/share/alsa/alsa.conf.d, which this alsa-lib's alsa.conf
# never reads: it looks in /etc/alsa/conf.d. Without it the default device
# bypassed PipeWire and had no mixer, so EmulationStation's volume, an ALSA
# mixer, changed nothing. Link the files where alsa.conf looks, as
# distributions do.
if ls "${TARGET_DIR}"/usr/share/alsa/alsa.conf.d/*-pipewire*.conf >/dev/null 2>&1; then
	mkdir -p "${TARGET_DIR}/etc/alsa/conf.d"
	for conf in "${TARGET_DIR}"/usr/share/alsa/alsa.conf.d/*-pipewire*.conf; do
		ln -sfn "/usr/share/alsa/alsa.conf.d/${conf##*/}" \
			"${TARGET_DIR}/etc/alsa/conf.d/${conf##*/}"
	done
fi

# VLC's program and desktop entries. The vlc package is in the image for
# libvlc, which EmulationStation plays its video previews through, and it is
# built with no interface (no Qt): `vlc` opened no window, yet its entry put
# "VLC media player" in every app list. VLC comes from Flathub instead -
# org.videolan.VLC.desktop in the overlay installs it on first launch - and
# /usr/bin/vlc runs that, where the image has Flatpak. libvlc and its
# plugins stay.
rm -f "${TARGET_DIR}/usr/bin/vlc" "${TARGET_DIR}/usr/bin/cvlc" \
	"${TARGET_DIR}/usr/bin/rvlc" "${TARGET_DIR}/usr/bin/vlc-wrapper" \
	"${TARGET_DIR}"/usr/share/applications/vlc*.desktop
if [ -x "${TARGET_DIR}/usr/bin/flatpak" ]; then
	printf '%s\n' '#!/bin/sh' '# VLC from Flathub (see post-build.sh).' \
		'exec /usr/bin/flathub-run org.videolan.VLC "$@"' \
		> "${TARGET_DIR}/usr/bin/vlc"
	chmod 0755 "${TARGET_DIR}/usr/bin/vlc"
fi

# ntp's S48sntp sets the clock once at boot, before NetworkManager has a
# connection, so it always failed ("pool.ntp.org lookup error"). The same
# one-shot step runs from NetworkManager's dispatcher when a connection comes
# up (/etc/NetworkManager/dispatcher.d/50-sntp); ntpd keeps time after it.
rm -f "${TARGET_DIR}/etc/init.d/S48sntp"
# Samba (network.config) is installed but not started: no boot script, so
# smbd and nmbd run only when someone starts them by hand.
rm -f "${TARGET_DIR}/etc/init.d/S91smb"
# And the SysV half of the same thing, which the line above does not reach.
# urandom-scripts installs /etc/init.d/S01seedrng; it is not selected any
# more (BR2_PACKAGE_INITSCRIPTS comes with BR2_INIT_BUSYBOX, and this is
# OpenRC), but Buildroot leaves a deselected package's files in an
# incremental target/, and the seeded trees carry one built when it was.
# sysv-rcs then runs it from the default runlevel and it fails exactly as
# the OpenRC service did:
#
#   * Starting /etc/init.d/S01seedrng
#   seedrng: Unable to create seed directory: Read-only file system
#
# Verified in QEMU against the image the nightly published: S01seedrng ran
# and failed, S16seedrng ran afterwards and is the one that matters.
rm -f "${TARGET_DIR}/etc/init.d/S01seedrng"

# Tunki Linux, not Buildroot, in /etc/os-release, which Buildroot writes
# before this runs. ID_LIKE keeps tools that know Buildroot working, and
# BUILD_ID and HW_BOARD say which build and board an image is, as ROCKNIX's
# os-release does.
SWIFT_LINUX_DIR="$(cd "$(dirname "$0")/../../.." && pwd)"
build_id=$(git -C "${SWIFT_LINUX_DIR}" rev-parse --short=12 HEAD 2>/dev/null || true)
board=$(readlink "${TARGET_DIR}/usr/share/boardinfo/current" 2>/dev/null || true)
{
	echo 'NAME="Tunki Linux"'
	echo 'ID=tunki'
	echo 'ID_LIKE=buildroot'
	echo 'PRETTY_NAME="Tunki Linux"'
	echo 'HOME_URL="https://github.com/MillerTechnologyPeru/swift-linux"'
	[ -n "${build_id}" ] && echo "BUILD_ID=${build_id}"
	[ -n "${board}" ] && echo "HW_BOARD=${board}"
} > "${TARGET_DIR}/usr/lib/os-release"
ln -sf ../usr/lib/os-release "${TARGET_DIR}/etc/os-release"

# The image's default hostname, BR2_TARGET_GENERIC_HOSTNAME, which Buildroot
# writes to /etc/hostname, for OpenRC's hostname service to set from
# /etc/conf.d/hostname in the boot runlevel and for S16hostname to fall back
# to. post-fakeroot.sh makes /etc/hostname a symlink to S16hostname's
# /run/hostname in the image.
default_hostname=$(cat "${TARGET_DIR}/etc/hostname")
sed -i "s/^hostname=.*/hostname=\"${default_hostname}\"/" "${TARGET_DIR}/etc/conf.d/hostname"
