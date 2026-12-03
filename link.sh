#!/bin/sh
# link.sh: symlinks every file of this repository to the same path under $HOME.
# A file already there is kept as <name>.bak. Safe to run again.
set -eu

repo=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
cd "$repo"

find . -type f ! -path './.git/*' ! -path ./link.sh ! -path ./README.md \
    ! -path ./LICENSE ! -path ./.gitignore -exec sh -c '
    set -eu
    repo=$1
    shift
    for f; do
        f=${f#./}
        src=$repo/$f
        dst=$HOME/$f
        if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
            continue
        fi
        mkdir -p "$(dirname -- "$dst")"
        if [ -e "$dst" ] || [ -L "$dst" ]; then
            if [ -e "$dst.bak" ] || [ -L "$dst.bak" ]; then
                echo "link.sh: $dst and $dst.bak both exist, skipped" >&2
                continue
            fi
            mv -- "$dst" "$dst.bak"
            echo "kept the old file as $dst.bak"
        fi
        ln -s -- "$src" "$dst"
        echo "linked $dst"
    done
' sh "$repo" {} +
