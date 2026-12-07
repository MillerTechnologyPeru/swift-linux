# Sourced by emulationstation-session, inside Sway: rotate the built-in panel
# to the way it is meant to be held.
#
# Some x86 handhelds (the GPD Pocket and Win among them) have a panel whose
# native scan-out is portrait. The kernel knows: it matches them by DMI name
# (drm_panel_orientation_quirks) and rotates the text console to suit, which
# shows in /sys/class/graphics/fbcon/rotate (0 upright, 1 clockwise, 2 upside
# down, 3 counter-clockwise). Sway does not read that, so this applies the
# same rotation to the built-in output, before EmulationStation draws.
#
# To override it, put one of auto, 0, 90, 180 or 270 in
# ~/.config/swift-linux/display-rotation.
setting="$HOME/.config/swift-linux/display-rotation"
want=auto
[ -r "$setting" ] && read -r want < "$setting"

case "$want" in
auto)
	case "$(cat /sys/class/graphics/fbcon/rotate 2>/dev/null)" in
	1) angle=90 ;;
	2) angle=180 ;;
	3) angle=270 ;;
	*) angle=0 ;;
	esac ;;
0|90|180|270) angle=$want ;;
*) angle="" ;;
esac

# The built-in panel: the first connected eDP or DSI connector. Sway names
# its outputs after them (card0-eDP-1 is eDP-1).
panel=""
for c in /sys/class/drm/card*-eDP-* /sys/class/drm/card*-DSI-*; do
	[ -r "$c/status" ] || continue
	[ "$(cat "$c/status")" = connected ] || continue
	panel="${c##*/}"
	panel="${panel#*-}"
	break
done

# Nothing to do for an upright panel unless the user asked for a rotation.
if [ -n "$angle" ] && [ -n "$panel" ] && { [ "$angle" != 0 ] || [ "$want" != auto ]; }; then
	swaymsg output "$panel" transform "$angle" >/dev/null 2>&1 || true
fi
