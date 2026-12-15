#!/bin/sh
# Check etc-on-data: that /etc is writable over a read-only image, that changes
# last, and that a newer image's accounts are merged with the ones added here.
#
#   util/etc-verify.sh
#
# Needs root and overlayfs, on Linux; the images and the data partition are
# made in a temporary directory, and this system's /etc is left alone. On a
# Mac, in a container (--privileged, to mount):
#
#   docker run --rm --privileged -v "$PWD:/src:ro" debian:13 sh /src/util/etc-verify.sh
#
# SHELL_UNDER_TEST="busybox ash" runs the script with another shell.
set -eu

SCRIPT="$(cd "$(dirname "$0")/.." && pwd)/sdk/board/common/rootfs-overlay/usr/libexec/etc-on-data"
RUN="$(mktemp -d)"
export ETC="$RUN/etc" DATA="$RUN/data" IMAGE_SHADOW="$RUN/shadow" CMDLINE="$RUN/cmdline"
mkdir "$ETC" "$DATA" "$RUN/v1" "$RUN/v2"
echo quiet > "$CMDLINE"

cleanup() {
	umount -l "$ETC" 2>/dev/null || true
	umount -l "$ETC" 2>/dev/null || true
	umount -l "$DATA" 2>/dev/null || true
	rm -rf "$RUN"
}
trap cleanup EXIT INT TERM

pass() { echo "  ok    $1"; }
fail() { echo "  FAIL  $1" >&2; exit 1; }
# has <file> <line> <label>
has() { grep -qxF "$2" "$1" && pass "$3" || { cat "$1" >&2; fail "$3"; }; }
hasnt() { ! grep -q "$2" "$1" && pass "$3" || { cat "$1" >&2; fail "$3"; }; }

# boot <image>: the image's /etc, read-only, then etc-on-data over it.
boot() {
	mount -o bind "$RUN/$1" "$ETC"
	mount -o remount,bind,ro "$ETC"
	cp "$RUN/$1.shadow" "$IMAGE_SHADOW"
	${SHELL_UNDER_TEST:-sh} "$SCRIPT" mount
}
shutdown() {
	${SHELL_UNDER_TEST:-sh} "$SCRIPT" umount
	umount "$ETC"
}

# Two images. The second adds a service (gdm), drops one (old), gives another
# a different ID (dbus), adds the user to a group, and has a new motd.
cat > "$RUN/v1/passwd" <<'E'
root:x:0:0:root:/root:/bin/sh
dbus:x:100:101:DBus:/run/dbus:/bin/false
old:x:101:102::/:/bin/false
user:x:1000:1000:Default User:/home/user:/bin/sh
nobody:x:65534:65534:nobody:/home:/bin/false
E
cat > "$RUN/v1/group" <<'E'
root:x:0:
wheel:x:10:root,user
video:x:28:user
dbus:x:101:
old:x:102:
input:x:103:user
user:x:1000:
E
cat > "$RUN/v1.shadow" <<'E'
root:*:::::::
dbus:*:::::::
old:*:::::::
user:$5$one:::::::
E
sed -e 's/^dbus:x:100:101/dbus:x:102:103/' -e '/^old/d' \
	-e '/^dbus/a gdm:x:100:101::/var/lib/gdm:/bin/false' "$RUN/v1/passwd" > "$RUN/v2/passwd"
sed -e 's/^dbus:x:101/dbus:x:103/' -e '/^old/d' -e 's/^input:x:103/input:x:104/' \
	-e '/^dbus/a gdm:x:101:\nrender:x:105:user' "$RUN/v1/group" > "$RUN/v2/group"
sed -e '/^old/d' -e 's/one/two/' -e '/^dbus/a gdm:*:::::::' "$RUN/v1.shadow" > "$RUN/v2.shadow"
for v in v1 v2; do
	echo "$v" > "$RUN/$v/motd"
	echo "$v" > "$RUN/$v/issue"
	ln -s /run/shadow "$RUN/$v/shadow"
done

echo "first boot:"
mount -t tmpfs tmpfs "$DATA"
mkdir "$DATA/lib"
# What an image without the overlay kept: a password changed here.
sed 's/one/mine/' "$RUN/v1.shadow" > "$DATA/lib/shadow"
boot v1
touch "$ETC/new-file" || fail "/etc is writable"
pass "/etc is writable"
[ -f "$ETC/shadow" ] && [ ! -L "$ETC/shadow" ] || fail "shadow is a file"
[ "$(stat -c %a "$ETC/shadow")" = 600 ] || fail "only root reads shadow"
pass "shadow is a file only root reads"
has "$ETC/shadow" 'user:$5$mine:::::::' "the password kept until now is still there"
[ ! -e "$DATA/etc/upper/passwd" ] || fail "nothing is copied before it is changed"
pass "nothing is copied before it is changed"

echo "changes:"
echo 'ana:x:1001:1001:Ana:/home/ana:/bin/sh' >> "$ETC/passwd"
echo 'ana:$5$ana:::::::' >> "$ETC/shadow"
sed -i -e 's/^wheel.*/wheel:x:10:root,user,ana/' -e 's/^video.*/video:x:28:/' "$ETC/group"
echo 'ana:x:1001:' >> "$ETC/group"
echo mine > "$ETC/issue"
cp "$ETC/passwd" "$RUN/passwd.before"
cp "$ETC/group" "$RUN/group.before"
shutdown
[ ! -e "$ETC/new-file" ] || fail "umount takes the overlay off"
pass "umount takes the overlay off"
boot v1
cmp -s "$ETC/passwd" "$RUN/passwd.before" && cmp -s "$ETC/group" "$RUN/group.before" ||
	fail "the same image changes no account"
pass "the same image changes no account"
[ -e "$ETC/new-file" ] || fail "a new file lasts"
pass "a new file lasts"
shutdown

echo "update:"
boot v2
has "$ETC/passwd" 'ana:x:1001:1001:Ana:/home/ana:/bin/sh' "a person added here stays"
has "$ETC/passwd" 'gdm:x:100:101::/var/lib/gdm:/bin/false' "the new image's account is added"
has "$ETC/passwd" 'dbus:x:102:103:DBus:/run/dbus:/bin/false' "a system account has the new image's ID"
hasnt "$ETC/passwd" '^old:' "an account the image dropped goes"
has "$ETC/group" 'dbus:x:103:' "a system group has the new image's ID"
has "$ETC/group" 'wheel:x:10:root,user,ana' "a member added here stays"
has "$ETC/group" 'video:x:28:' "a member removed here stays out"
has "$ETC/group" 'render:x:105:user' "the new image's group has its members"
has "$ETC/group" 'input:x:104:user' "a group's members keep with its new ID"
has "$ETC/shadow" 'user:$5$mine:::::::' "a password set here stays"
has "$ETC/shadow" 'ana:$5$ana:::::::' "so does the added person's"
has "$ETC/shadow" 'gdm:*:::::::' "the new account has its shadow entry"
hasnt "$ETC/shadow" '^old:' "and the dropped one has none"
for f in passwd group shadow; do
	[ -z "$(cut -d: -f1 "$ETC/$f" | sort | uniq -d)" ] || fail "no name is twice in $f"
done
pass "no name is there twice"
has "$ETC/motd" v2 "a file left alone is the new image's"
has "$ETC/issue" mine "a file changed here is still changed"
cmp -s "$ETC/shadow" "$DATA/lib/shadow" || fail "the older image can read the passwords"
pass "the older image can read the passwords"

echo "removal:"
for f in passwd shadow group; do sed -i '/^ana:/d' "$ETC/$f"; done
sed -i 's/,ana$//' "$ETC/group"
shutdown
boot v1
hasnt "$ETC/passwd" '^ana:' "a removed person stays removed, back on the first image"
hasnt "$ETC/group" 'ana' "from the groups too"
has "$ETC/passwd" 'dbus:x:100:101:DBus:/run/dbus:/bin/false' "and that image's IDs are back"
shutdown

echo "without the overlay:"
echo "quiet etc=image" > "$CMDLINE"
boot v1 > /dev/null
[ ! -e "$ETC/new-file" ] || fail "etc=image leaves it out"
pass "etc=image leaves it out"
umount "$ETC"

echo "PASS"
