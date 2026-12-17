# fish is the interactive shell inside boxes only; the host runs dash.
set -g fish_greeting

# ~/.local/bin (pip --user, pipx, uv) first, as most systems do.
if not contains -- $HOME/.local/bin $PATH
    set -gx PATH $HOME/.local/bin $PATH
end

# Scripts from these dotfiles (tmux-popup, hx-cwd, fzf-bat-preview), last,
# so none of them can take the place of a system command with the same name.
# Boxes mount $HOME at the same path, so this works inside them too.
set -l dotfiles_bin (path dirname $__fish_config_dir)/bin
if not contains -- $dotfiles_bin $PATH
    set -gx PATH $PATH $dotfiles_bin
end

# helix for editing, also when yazi opens a file.
set -gx EDITOR hx
set -gx VISUAL hx

if status is-interactive

    # Every interactive terminal runs inside tmux, which the popup needs.
    # The session goes away when the terminal closes (see tmux.conf).
    if not set -q TMUX; and type -q tmux
        exec tmux new-session
    end

    if type -q zoxide
        zoxide init fish | source
    end

    if type -q fzf
        fzf --fish | source
    end

end
