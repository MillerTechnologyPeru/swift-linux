#!/bin/sh
# Makes the Buildroot that swift-linux builds with: upstream Buildroot, as the
# buildroot submodule pins it, with the patches in buildroot-patches applied
# in the order their numbers give. Prints the tree's path.
#
#   util/prepare-buildroot.sh [base]
#
# base is the upstream commit to start from (default: the submodule's).
#
# The tree is made in .buildroot, a fixed path, so that output trees built
# with it keep working from one build to the next. It is only remade when the
# base or a patch changes: a digest of both is kept in the tree, and a tree
# whose digest matches is used as it is.
#
# The submodule itself is left untouched. Patching it where it is would leave
# it modified, and a submodule update would then either refuse or undo the
# patches.
#
# The tree is an export of the commit, not a checkout: it has no .git, so
# nothing in it can drift from what the digest says it is.
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
src=$repo/buildroot
patches=$repo/buildroot-patches
dst=${BUILDROOT_PREPARED:-$repo/.buildroot}
stamp=.swift-linux-prepared

base=$(git -C "$src" rev-parse "${1:-HEAD}^{commit}")

digest=$( {
	echo "$base"
	for p in "$patches"/*.patch; do
		[ -e "$p" ] || continue
		basename "$p"
		cat "$p"
	done
} | sha256sum | cut -d' ' -f1)

if [ -f "$dst/$stamp" ] && [ "$(cat "$dst/$stamp")" = "$digest" ]; then
	echo "$dst"
	exit 0
fi

# Only ever remove a tree this script made.
if [ -e "$dst" ] && [ ! -f "$dst/$stamp" ]; then
	echo "prepare-buildroot: $dst exists and was not made here; not replacing it" >&2
	exit 1
fi

# Made beside the tree and moved into place once every patch has applied, so
# a patch that fails leaves the last good tree where it was.
tmp=$dst.new
rm -rf "$tmp"
mkdir -p "$tmp"
git -C "$src" archive "$base" | tar -x -C "$tmp"
for p in "$patches"/*.patch; do
	[ -e "$p" ] || continue
	# patch, not git apply: .buildroot is inside swift-linux's own checkout,
	# where git apply takes paths from the top of that repository and
	# quietly skips every one outside the directory it runs in.
	if ! patch -d "$tmp" -p1 -s --batch --forward --no-backup-if-mismatch -i "$p"; then
		echo "prepare-buildroot: $(basename "$p") does not apply to $base" >&2
		rm -rf "$tmp"
		exit 1
	fi
done
echo "$digest" > "$tmp/$stamp"

# What a build left in the last tree and Buildroot does not have - an
# in-tree output directory, a .config - moves into the new one rather than
# going with the old.
if [ -d "$dst" ]; then
	for e in "$dst"/* "$dst"/.[!.]*; do
		[ -e "$e" ] || [ -L "$e" ] || continue
		n=$(basename "$e")
		[ "$n" = "$stamp" ] && continue
		[ -e "$tmp/$n" ] || [ -L "$tmp/$n" ] || mv "$e" "$tmp/$n"
	done
fi
# Downloads stay in the submodule's dl, where they were before there was a
# prepared tree, so remaking it never costs a download. Builds that set
# BR2_DL_DIR, as CI does, do not use it.
if [ ! -e "$tmp/dl" ] && [ ! -L "$tmp/dl" ]; then
	mkdir -p "$src/dl"
	ln -s "$src/dl" "$tmp/dl"
fi

rm -rf "$dst"
mv "$tmp" "$dst"
echo "$dst"
