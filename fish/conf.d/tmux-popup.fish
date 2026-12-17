# Shell side of the tmux popup (~/.config/bin/tmux-popup).

status is-interactive; or return

function __tmux_popup_state
    if set -q XDG_RUNTIME_DIR
        echo $XDG_RUNTIME_DIR/tmux-popup-(id -u)
    else
        echo /tmp/tmux-popup-(id -u)
    end
end

# Inside a popup: remember the folder when the shell exits, so it can be
# carried back to the pane the popup was opened from.
if set -q TMUX_POPUP_EXIT
    function __tmux_popup_exit --on-event fish_exit
        printf '%s\n' $PWD >$TMUX_POPUP_EXIT 2>/dev/null
    end
end

# In a normal pane: when a popup closes, tmux-popup writes the popup's last
# folder to a file and sends SIGUSR1. Change to it and redraw the prompt.
if set -q TMUX_PANE
    function __tmux_popup_cd --on-signal SIGUSR1
        set -l file (__tmux_popup_state)/(string replace '%' '' -- $TMUX_PANE).cd
        test -f $file; or return
        read -l dir <$file
        rm -f -- $file
        if test -n "$dir"; and test -d "$dir"; and test "$dir" != "$PWD"
            cd -- $dir
            commandline -f repaint
        end
    end
end
