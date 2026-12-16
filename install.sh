#!/bin/sh
# install.sh: link these dotfiles into place.
#
#   ./install.sh            link everything
#   ./install.sh --dry-run  show what would change, change nothing
#
# Each config folder is linked as a whole into ~/.config (so programs that
# save their own settings, like htop, write back into this repo), and each
# script in bin/ is linked into ~/.local/bin. Anything already in the way
# that is not our link is renamed to NAME.bak-DATE first. Safe to run again.
set -eu

usage() { sed -n '2,10s/^# \{0,1\}//p' "$0"; }

dry=0
case ${1:-} in
'') ;;
-n | --dry-run) dry=1 ;;
-h | --help) usage; exit 0 ;;
*) usage >&2; exit 2 ;;
esac

repo=$(cd -- "$(dirname -- "$0")" && pwd -P)
config=${XDG_CONFIG_HOME:-$HOME/.config}
bin=$HOME/.local/bin
stamp=$(date +%Y%m%d-%H%M%S)

configs="fish foot htop mango noctalia tmux yazi"

run() {
    if [ "$dry" -eq 1 ]; then
        printf '  would run: %s\n' "$*"
    else
        "$@"
    fi
}

link() {
    src=$1
    dst=$2
    if [ -L "$dst" ] && [ "$(readlink -- "$dst")" = "$src" ]; then
        printf 'ok      %s\n' "$dst"
        return 0
    fi
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        printf 'backup  %s -> %s.bak-%s\n' "$dst" "$dst" "$stamp"
        run mv -- "$dst" "$dst.bak-$stamp"
    fi
    printf 'link    %s -> %s\n' "$dst" "$src"
    run mkdir -p -- "$(dirname -- "$dst")"
    run ln -s -- "$src" "$dst"
}

for name in $configs; do
    [ -d "$repo/$name" ] || continue
    link "$repo/$name" "$config/$name"
done

for script in "$repo"/bin/*; do
    [ -f "$script" ] || continue
    link "$script" "$bin/${script##*/}"
done

if [ "$dry" -eq 1 ]; then
    echo "Dry run: nothing was changed."
fi
