# yazi; when you quit, the shell moves to the folder yazi was in.
# Inside tmux, yazi gets the pane's number as its client id, so the tmux
# popup can send it a cd with `ya emit-to`.
function y --description 'yazi, then cd to its folder on quit'
    set -l tmp (mktemp -t yazi-cwd.XXXXXX)
    set -l opts --cwd-file=$tmp
    if set -q TMUX_PANE
        set -a opts --client-id (string replace '%' '' -- $TMUX_PANE)
    end
    command yazi $opts $argv
    set -l st $status
    if read -l dir <$tmp; and test -n "$dir"; and test "$dir" != "$PWD"; and test -d "$dir"
        cd -- $dir
    end
    rm -f -- $tmp
    return $st
end
