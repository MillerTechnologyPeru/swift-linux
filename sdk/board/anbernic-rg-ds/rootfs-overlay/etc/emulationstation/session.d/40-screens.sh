# Sourced by emulationstation-session, inside Sway: where EmulationStation
# draws on the two panels.
#
# With the dii-ess-aye theme (on the RG DS: 640x480 panels, the theme's
# canvas), as its own scripts set it up: EmulationStation draws one
# 1920x480 canvas, a floating window at the layout's origin across both
# panels - the top panel's view in the canvas's first third, the bottom's
# in the second, where EmulationStation's own menus centre, the last third
# off the panels - and the bottom panel stays on for it. The theme is
# chosen once, the first time; a user who picks another theme gets the
# other mode from the next session.
#
# Otherwise, as upstream runs EmulationStation on these devices: on the top
# panel only, the bottom one off whenever EmulationStation's window opens
# (it opens a new one when a game ends), as it would be empty and a tap
# there would take the focus away.
es_conf="$HOME/.emulationstation/es_settings.cfg"
dii_dir=/usr/share/emulationstation/themes/dii-ess-aye

es_setting() {	# es_setting <name> <value>: a string setting, added or changed
	if grep -q "name=\"$1\"" "$es_conf"; then
		sed -i "s|<string name=\"$1\" value=\"[^\"]*\" />|<string name=\"$1\" value=\"$2\" />|" "$es_conf"
	else
		sed -i "s|</config>|\t<string name=\"$1\" value=\"$2\" />\n</config>|" "$es_conf"
	fi
}

top_mode=""
for m in /sys/class/drm/card*-DSI-2/modes; do
	[ -r "$m" ] && read -r top_mode < "$m" && break
done
top_width=${top_mode%%x*}

# The panels side by side by their real width (the Plus's are 1024).
case "$top_width" in
	''|*[!0-9]*) ;;
	*) swaymsg -q "output DSI-1 pos $top_width 0" ;;
esac

if [ ! -f "$es_conf" ]; then
	mkdir -p "${es_conf%/*}"
	printf '<?xml version="1.0"?>\n<config>\n</config>\n' > "$es_conf"
fi
if [ -d "$dii_dir" ] && [ "$top_mode" = 640x480 ] && \
   [ ! -f "$HOME/.emulationstation/.dii-ess-aye-chosen" ]; then
	es_setting ThemeSet dii-ess-aye
	es_setting FullScreenMenu false
	es_setting GameTransitionStyle fade
	touch "$HOME/.emulationstation/.dii-ess-aye-chosen"
fi

theme=$(sed -n 's/.*name="ThemeSet" value="\([^"]*\)".*/\1/p' "$es_conf" | head -1)
if [ "$theme" = dii-ess-aye ] && [ -d "$dii_dir" ] && [ "$top_mode" = 640x480 ]; then
	swaymsg -q 'output DSI-1 power on'
	swaymsg -q 'for_window [app_id="emulationstation"] floating enable, fullscreen disable, move absolute position 0 0, focus'
	# shellcheck disable=SC2034 # read by emulationstation-session
	ES_EXTRA_ARGS="--resolution 1920 480"
else
	swaymsg -q 'output DSI-1 power off'
	swaymsg -q 'for_window [app_id="emulationstation"] move window to output DSI-2, focus output DSI-2, output DSI-1 power off'
fi
