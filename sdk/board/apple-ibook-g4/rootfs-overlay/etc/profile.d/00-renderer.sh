# Pick wlroots' renderer: pixman for EmulationStation, GLES2 otherwise.
#
# EmulationStation composites with pixman. Under GLES2 it draws with the
# Radeon, but that hung the machine within minutes; under pixman it gets
# no DRM device, so Mesa falls back to softpipe: slow, but it stays up.
#
# The other sessions keep the Radeon. On big-endian PowerPC, foot, swaybar
# and Mesa's software Wayland EGL name their 8888 shm buffers by their
# bytes, BGRA8888 and BGRX8888, for which GLES2 has no upload format, so
# under GLES2 those clients exit with "Unsupported format".
# Named to sort before sway.sh, which execs the session.
if [ -x /usr/bin/emulationstation ]; then
	export WLR_RENDERER=pixman
else
	export WLR_RENDERER=gles2
fi
