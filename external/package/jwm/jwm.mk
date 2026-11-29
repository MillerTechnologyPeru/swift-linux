################################################################################
#
# jwm
#
################################################################################

JWM_VERSION = 2.4.6
JWM_SOURCE = jwm-$(JWM_VERSION).tar.xz
JWM_SITE = https://github.com/joewing/jwm/releases/download/v$(JWM_VERSION)
JWM_LICENSE = MIT (JWM), GPL-3.0-only (EasyBlue artwork)
JWM_LICENSE_FILES = LICENSE COPYING.EasyBlue
JWM_DEPENDENCIES = \
	host-pkgconf \
	jpeg \
	libpng \
	xlib_libX11 \
	xlib_libXext \
	xlib_libXft \
	xlib_libXrender \
	$(TARGET_NLS_DEPENDENCIES)

JWM_CONF_OPTS = \
	--disable-cairo \
	--disable-pango \
	--disable-rsvg \
	--disable-xinerama \
	--disable-xmu \
	--disable-xpm

# EasyOS Scarthgap 6.0's JWM theme, icons and wallpaper.
JWM_EASYBLUE_SITE = https://distro.ibiblio.org/easyos/noarch/packages/pet/pet_packages-noarch
JWM_EASYBLUE_THEME = jwm3_theme_easyblue-20220415
JWM_EASYBLUE_ICONS = desk_icon_theme_easyblue2-20240615
JWM_EASYBLUE_WALLPAPER = desk_background_rocky_beach_wa-20240615
JWM_EXTRA_DOWNLOADS = $(addprefix $(JWM_EASYBLUE_SITE)/, \
	$(addsuffix .pet,$(JWM_EASYBLUE_THEME) $(JWM_EASYBLUE_ICONS) $(JWM_EASYBLUE_WALLPAPER)))
JWM_EASYBLUE_DATADIR = /usr/share/jwm/easyblue

# PET files append a 32-byte MD5 footer to a gzip-compressed tar archive.
# Buildroot verifies the complete downloads against jwm.hash first.
define JWM_UNPACK_EASYBLUE
	mkdir -p $(@D)/easyblue
	for archive in $(notdir $(JWM_EXTRA_DOWNLOADS)); do \
		head -c -32 "$(JWM_DL_DIR)/$$archive" | \
			$(TAR) -xzf - -C $(@D)/easyblue || exit 1; \
	done
	cp $(JWM_PKGDIR)/COPYING.EasyBlue $(@D)/COPYING.EasyBlue
endef
JWM_POST_EXTRACT_HOOKS += JWM_UNPACK_EASYBLUE

define JWM_INSTALL_SWIFT_LINUX_SESSION
	$(INSTALL) -D -m 0755 $(JWM_PKGDIR)/jwm-session $(TARGET_DIR)/usr/bin/jwm-session
	$(INSTALL) -D -m 0644 $(JWM_PKGDIR)/system.jwmrc $(TARGET_DIR)/etc/system.jwmrc
	$(INSTALL) -d $(TARGET_DIR)$(JWM_EASYBLUE_DATADIR)/icons
	sed 's/Open Sans/DejaVu Sans/g' \
		$(@D)/easyblue/$(JWM_EASYBLUE_THEME)/root/.jwm/themes/EasyBlue-jwmrc \
		> $(TARGET_DIR)$(JWM_EASYBLUE_DATADIR)/theme.jwmrc
	$(INSTALL) -m 0644 -t $(TARGET_DIR)$(JWM_EASYBLUE_DATADIR)/icons \
		$(@D)/easyblue/$(JWM_EASYBLUE_ICONS)/usr/local/lib/X11/themes/EasyBlue2/*.png
	$(INSTALL) -m 0644 \
		$(@D)/easyblue/$(JWM_EASYBLUE_WALLPAPER)/usr/share/backgrounds/rocky-beach-wa.jpg \
		$(TARGET_DIR)$(JWM_EASYBLUE_DATADIR)/rocky-beach-wa.jpg
	$(INSTALL) -m 0644 $(@D)/COPYING.EasyBlue $(TARGET_DIR)$(JWM_EASYBLUE_DATADIR)/
endef
JWM_POST_INSTALL_TARGET_HOOKS += JWM_INSTALL_SWIFT_LINUX_SESSION

$(eval $(autotools-package))
