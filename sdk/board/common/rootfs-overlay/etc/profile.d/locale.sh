# The default locale, for logins that don't choose one. Without it they run
# under "C", which is ASCII: foot refuses to start, and Homebrew's Ruby fails
# on the first UTF-8 byte it reads ("\xE2" on US-ASCII). greetd sources
# /etc/profile before the session starts, so this covers desktops whose
# session script sets no LANG (Cacao's), as well as SSH and the console.
# en_US.UTF-8 is generated into the image (see image.config).
if [ -z "$LANG" ] && [ -z "$LC_ALL" ]; then
	export LANG=en_US.UTF-8
fi
