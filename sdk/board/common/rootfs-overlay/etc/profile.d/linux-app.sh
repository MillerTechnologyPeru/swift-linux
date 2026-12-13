# The desktop entries and icons of apps installed while the system runs
# (`linux-app install --system`). They are in /var/lib/linux-app/.exports,
# and /var/lib/linux-app links to /data/apps, as Flatpak keeps its system
# apps' in /var/lib/flatpak/exports. They come first, so an app installed
# over one of the image's own is the one docks and menus list.
#
# Sorted before sway.sh, which starts the session from the console login.
case ":${XDG_DATA_DIRS:=/usr/local/share:/usr/share}:" in
*:/var/lib/linux-app/.exports/share:*) ;;
*) XDG_DATA_DIRS="/var/lib/linux-app/.exports/share:${XDG_DATA_DIRS}" ;;
esac
export XDG_DATA_DIRS
