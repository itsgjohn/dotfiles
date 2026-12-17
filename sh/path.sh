# sh/path.sh: put the scripts from these dotfiles on PATH, for login shells.
#
# Source it from a login shell's startup file (the installer adds it to
# /etc/profile.d), so bash, sh and everything started from the login
# session (the compositor, foot, tmux) can find them:
#
#   . "${XDG_CONFIG_HOME:-$HOME/.config}/sh/path.sh"
#
# The folder goes at the END of PATH, so a script here can never take the
# place of a system command with the same name. ~/.local/bin, where pip,
# pipx and uv install, is left as it is. Safe to source more than once.
# POSIX sh; nothing here runs commands.
_dotfiles_bin=${XDG_CONFIG_HOME:-$HOME/.config}/bin
case ":${PATH:-}:" in
*":$_dotfiles_bin:"*) ;;
*) PATH=${PATH:+$PATH:}$_dotfiles_bin; export PATH ;;
esac
unset _dotfiles_bin
