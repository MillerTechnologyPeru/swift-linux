# Homebrew, once brew-setup has installed it: its bin, sbin, man and info
# directories, through brew's own shellenv.
if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
	eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi
