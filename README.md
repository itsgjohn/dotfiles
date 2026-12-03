# dotfiles

Personal configs for the Void system. The layout mirrors `$HOME`: the file
`.config/foot/foot.ini` here becomes `~/.config/foot/foot.ini`.

```
git clone https://github.com/itsgjohn/dotfiles ~/.dotfiles
~/.dotfiles/link.sh
```

The installer does this itself when it has a network. `link.sh` symlinks each
file into place, so editing a file under `~` edits the repository, and
`git -C ~/.dotfiles diff` shows what you changed. A file that was already there
is kept as `<name>.bak`. Running `link.sh` again is safe; run it after adding a
file. Log out and in (or press Super+R for Mango) to apply.

| File | What it sets |
| --- | --- |
| `.config/mango/config.conf` | Reads the system config first (keyboard layout from the installer, Noctalia start), then adds keys and the colours. |
| `.config/noctalia/config.toml` | Noctalia: dark theme with the `Ember` palette, no setup wizard. |
| `.config/noctalia/palettes/Ember.json` | Near-black, warm off-white, burnt orange. |
| `.config/foot/foot.ini` | Terminal font and the same colours. |
| `.config/fish/config.fish` | No greeting; zoxide and fzf. |

Keys added here: Super+Return terminal, Super+Space launcher, Super+L lock,
Super+Q close window. The system's keys keep working (Super+M quits Mango).
