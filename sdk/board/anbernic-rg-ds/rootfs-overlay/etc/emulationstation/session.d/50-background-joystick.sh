# Sourced by emulationstation-session. On the RG DS a tap on the bottom
# touchscreen can take the keyboard focus from EmulationStation, after which
# SDL drops all pad input; BackgroundJoystickInput keeps EmulationStation
# reading the pad regardless, as upstream sets it on this device. Added once,
# so a user who turns it off keeps it off.
es_conf="$HOME/.emulationstation/es_settings.cfg"
if [ ! -f "$es_conf" ]; then
	mkdir -p "${es_conf%/*}"
	printf '<?xml version="1.0"?>\n<config>\n</config>\n' > "$es_conf"
fi
if ! grep -q 'name="BackgroundJoystickInput"' "$es_conf"; then
	sed -i 's|</config>|\t<bool name="BackgroundJoystickInput" value="true" />\n</config>|' "$es_conf"
fi
