#!/bin/sh
# Pack this build's root filesystem (and, on a Chromebook, its kernel
# partition) into a signed RAUC update bundle, for "rauc install".
#
#   make-bundle.sh <BINARIES_DIR> <target name>
#
# Run from the boards' post-image scripts. A bundle is made only when
# SWIFT_LINUX_RAUC_KEY names the private signing key; the certificate is
# SWIFT_LINUX_RAUC_CERT, by default cert.pem beside the key. It must be the
# one in the image's /etc/rauc/keyring.pem, or issued by it. The key is never
# kept in this repository. SWIFT_LINUX_VERSION sets the bundle's version.
set -e
BINARIES_DIR="$1"; TARGET="$2"
[ -n "$BINARIES_DIR" ] && [ -n "$TARGET" ] || { echo "make-bundle: missing args" >&2; exit 1; }

OUT="${BINARIES_DIR}/swift-linux-$TARGET.raucb"
# A tree that is built again must not keep the last build's bundle.
rm -f "$OUT"

if [ -z "${SWIFT_LINUX_RAUC_KEY:-}" ]; then
	echo "make-bundle: SWIFT_LINUX_RAUC_KEY is not set; no update bundle"
	exit 0
fi
CERT="${SWIFT_LINUX_RAUC_CERT:-$(dirname "$SWIFT_LINUX_RAUC_KEY")/cert.pem}"
[ -f "$SWIFT_LINUX_RAUC_KEY" ] && [ -f "$CERT" ] || \
	{ echo "make-bundle: no key or certificate at $SWIFT_LINUX_RAUC_KEY, $CERT" >&2; exit 1; }

# The compatible string the image itself checks bundles against.
CONF="${TARGET_DIR}/etc/rauc/system.conf"
[ -f "$CONF" ] || { echo "make-bundle: $TARGET has no RAUC config; no update bundle"; exit 0; }
COMPATIBLE=$(sed -n 's/^compatible=//p' "$CONF")

WORK="${BINARIES_DIR}/rauc-bundle"
rm -rf "$WORK"
mkdir -p "$WORK"
cp "${BINARIES_DIR}/rootfs.erofs" "$WORK/rootfs.img"
cat > "$WORK/manifest.raucm" <<END
[update]
compatible=$COMPATIBLE
version=${SWIFT_LINUX_VERSION:-$(date -u +%Y%m%d%H%M%S)}

[bundle]
format=verity

[image.rootfs]
filename=rootfs.img
END

# A Chromebook's kernel has a slot of its own. Both slots' kernels are alike:
# each finds its root filesystem relative to the partition it booted from.
if grep -q '^\[slot\.kernel\.' "$CONF"; then
	cp "${BINARIES_DIR}/vmlinux.kpart.A" "$WORK/kernel.img"
	printf '\n[image.kernel]\nfilename=kernel.img\n' >> "$WORK/manifest.raucm"
fi

"${HOST_DIR}/bin/rauc" bundle --cert="$CERT" --key="$SWIFT_LINUX_RAUC_KEY" "$WORK" "$OUT"
rm -rf "$WORK"
echo "make-bundle: $OUT"
