# Pick wlroots' renderer for Sway on big-endian PowerPC.
#
# foot, swaybar and Mesa's software Wayland EGL name their 8888 shm buffers
# by their bytes, BGRA8888 and BGRX8888, which the pixman renderer accepts
# and the GLES2 renderer does not: GLES2 has no upload format for those
# bytes, so it rejects the buffers and the clients exit with "Unsupported
# format". The desktop session, built from those clients, uses pixman.
#
# But pixman offers clients no DRM device, so Mesa there falls back to
# softpipe on the CPU, and EmulationStation, an EGL client, crawls: a frame
# takes seconds and loading its systems takes minutes. EmulationStation
# draws with the Radeon through dmabufs, which the GLES2 renderer takes, and
# runs no shm clients, so the image that boots into it keeps GLES2.
# Named to sort before sway.sh, which execs the session.
if [ -x /usr/bin/emulationstation ]; then
	export WLR_RENDERER=gles2
else
	export WLR_RENDERER=pixman
fi
