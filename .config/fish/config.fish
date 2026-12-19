# fish is the interactive shell inside boxes only; the host runs BusyBox ash.
set -g fish_greeting

# ~/.local/bin first, as most systems do: the scripts from these dotfiles
# (tmux-pick, tmux-idle-kill, tmux-popup, hx-cwd, fzf-bat-preview) and pip,
# pipx and uv installs. In a box, ~/.local is your box's changes over your
# host ~/.local over these defaults, so your own copy of a script wins.
if not contains -- $HOME/.local/bin $PATH
    set -gx PATH $HOME/.local/bin $PATH
end

# helix for editing, also when yazi opens a file.
set -gx EDITOR hx
set -gx VISUAL hx

if status is-interactive

    # Every interactive terminal runs inside tmux, which the popup needs.
    # tmux-pick asks which session to open (or starts one); closing the
    # terminal closes the session unless something is still running in it
    # (see tmux.conf).
    if not set -q TMUX; and type -q tmux
        exec tmux-pick
    end

    if type -q zoxide
        zoxide init fish | source
    end

    if type -q fzf
        fzf --fish | source
    end

end
