set -g fish_greeting

if status is-interactive

    if type -q zoxide
        zoxide init fish | source
    end
    
    if type -q fzf
        fzf --fish | source
    end
    
end
