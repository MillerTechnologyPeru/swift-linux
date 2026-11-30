# Composite with wlroots' pixman renderer. On big-endian PowerPC, foot,
# swaybar and Mesa's Wayland EGL name their 8888 buffers by their bytes,
# BGRA8888 and BGRX8888, which pixman accepts and the GLES2 renderer does
# not: GLES2 has no upload format for those bytes, so it rejects the
# buffers and the clients exit with "Unsupported format".
# Named to sort before sway.sh, which execs the session.
export WLR_RENDERER=pixman
