#!/bin/sh
# Install Homebrew (see brew-setup) in a terminal window, so its progress and
# any error can be read, and keep the window until Enter is pressed. Only on
# arm64 and x86_64 images.
exec foot sh -c '/usr/bin/brew-setup; echo; printf "Press Enter to close. "; read -r _'
