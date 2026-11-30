# Pick wlroots' renderer: pixman for EmulationStation, GLES2 otherwise.
#
# EmulationStation composites with pixman. Under GLES2 it draws with the
# Radeon, but that hung the machine within minutes; under pixman it gets
# no DRM device, so Mesa falls back to softpipe: slow, but it stays up.
#
# The other sessions composite on the Radeon with GLES2, as on every other
# platform. One catch remains there: on big-endian PowerPC, foot, swaybar
# and Mesa's software Wayland EGL name their 8888 shm buffers by their
# bytes, BGRA8888 and BGRX8888, for which wlroots' GLES2 renderer has no
# upload format, so those clients exit with "Unsupported format".
# Named to sort before sway.sh, which execs the session.
if [ -x /usr/bin/emulationstation ]; then
	export WLR_RENDERER=pixman
else
	export WLR_RENDERER=gles2
	# r300 tiles the buffers Xwayland's glamor renders into, and they
	# reach the compositor as if linear: within seconds the screen turns
	# to smeared horizontal bands. Linear buffers draw cleanly.
	export RADEON_DEBUG=notiling
fi
