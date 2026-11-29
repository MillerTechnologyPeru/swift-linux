################################################################################
#
# jwm
#
################################################################################

JWM_VERSION = 2.4.6
JWM_SOURCE = jwm-$(JWM_VERSION).tar.xz
JWM_SITE = https://github.com/joewing/jwm/releases/download/v$(JWM_VERSION)
JWM_LICENSE = MIT
JWM_LICENSE_FILES = LICENSE
JWM_DEPENDENCIES = \
	host-pkgconf \
	libpng \
	xlib_libX11 \
	xlib_libXext \
	xlib_libXft \
	xlib_libXrender \
	$(TARGET_NLS_DEPENDENCIES)

JWM_CONF_OPTS = \
	--disable-cairo \
	--disable-jpeg \
	--disable-pango \
	--disable-rsvg \
	--disable-xinerama \
	--disable-xmu \
	--disable-xpm

define JWM_INSTALL_SWIFT_LINUX_SESSION
	$(INSTALL) -D -m 0755 $(JWM_PKGDIR)/jwm-session $(TARGET_DIR)/usr/bin/jwm-session
	$(INSTALL) -D -m 0644 $(JWM_PKGDIR)/system.jwmrc $(TARGET_DIR)/etc/system.jwmrc
endef
JWM_POST_INSTALL_TARGET_HOOKS += JWM_INSTALL_SWIFT_LINUX_SESSION

$(eval $(autotools-package))
