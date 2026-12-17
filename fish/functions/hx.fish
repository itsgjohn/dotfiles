# helix; when it exits, the shell moves to helix's folder, so a :cd inside
# helix carries over. The work is done by ~/.config/bin/hx-cwd.
function hx --wraps hx --description 'helix, then cd to its folder on exit'
    set -l hx_cwd (path dirname $__fish_config_dir)/bin/hx-cwd
    if not test -x $hx_cwd
        command hx $argv
        return
    end
    set -l tmp (mktemp -t hx-cwd.XXXXXX)
    $hx_cwd $tmp $argv
    set -l st $status
    # Give the watcher a moment to notice helix is gone and stop writing.
    sleep 0.25
    if read -l dir <$tmp; and test -n "$dir"; and test "$dir" != "$PWD"; and test -d "$dir"
        cd -- $dir
    end
    rm -f -- $tmp
    return $st
end
