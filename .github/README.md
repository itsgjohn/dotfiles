# dotfiles

Configs for the host home directory, kept as a bare git repo: git's data
sits in `~/.config/dotfiles.git` and the files sit in their real places
under `~` (`~/.config/...`, `~/.local/bin/...`). There is no `.git` in `~`,
so searches in your home work as usual.

The terminal tools (fish, tmux, helix, yazi, htop and the search helpers)
run only inside boxes, which mount `$HOME` at the same path, so they read
these files from there. Nothing here needs them on the host, whose shell is
dash. All scripts are POSIX sh.

## Install

The installer does this. By hand, in your home folder:

```sh
git clone --bare https://github.com/itsgjohn/dotfiles ~/.config/dotfiles.git
git --git-dir=$HOME/.config/dotfiles.git --work-tree=$HOME checkout
git --git-dir=$HOME/.config/dotfiles.git config status.showUntrackedFiles no
```

1. **Clone** copies only git's data into `~/.config/dotfiles.git`.
2. **Checkout** puts the files in their places. If a file is already there,
   git refuses and names it: rename it to `NAME.bak`, then run it again.
3. **Config** makes `dot status` list only the files the repo tracks, not
   everything else in `~`.

## Day to day: `dot`

`dot` is `git` for these dotfiles (`~/.local/bin/dot`, a POSIX sh script,
so it works the same in dash on the host and in fish in the boxes):

```sh
dot status                         # what changed
dot add ~/.config/foot/foot.ini    # also how you start tracking a new file
dot commit -m 'foot: bigger font'
dot push
dot pull
```

Plain `git` doesn't know about this repo, so use `dot` for it.

## PATH

The scripts live in `~/.local/bin`. Fish inside boxes puts it at the front
of PATH. On the host the installer adds it to the login shell's PATH.

## What's here

| Path | What it does |
| --- | --- |
| `.config/fish/` | Interactive shell inside boxes. Adds `~/.local/bin` to PATH, starts tmux, sets helix as editor, zoxide and fzf. |
| `.config/fish/functions/y.fish` | `y`: yazi; the shell moves to yazi's folder when you quit. |
| `.config/fish/functions/hx.fish` | `hx`: helix; the shell moves to helix's folder (after `:cd`) when it exits. |
| `.config/fish/conf.d/tmux-popup.fish` | Shell side of the popup (see below). |
| `.config/tmux/tmux.conf` | tmux, with Alt+p for the popup. Sessions close with their terminal. |
| `.config/yazi/` | `s` file-name search, `S` content search, Ctrl+s live ripgrep (search.yazi). |
| `.config/htop/htoprc` | One line per program, CPU %, memory %, RAM, tree view, sorted by RAM. |
| `.config/foot/`, `.config/mango/`, `.config/noctalia/` | Terminal, compositor and shell configs. |
| `.local/bin/dot` | git for these dotfiles. |
| `.local/bin/tmux-popup` | Opens and closes the popup and carries its folder back. |
| `.local/bin/hx-cwd` | Runs helix and records its folder, for `hx`. |
| `.local/bin/fzf-bat-preview` | Preview for content search. |
| `.github/` | This README and the tests. |

## The popup (Alt+p)

Alt+p opens a shell in a tmux popup, starting in the folder of whatever you
are in: fish, yazi or helix. Alt+p again, or `exit`, closes it and deletes
its session. The popup's last folder then goes back to where you opened it:

- **fish**: changes folder and redraws the prompt; half-typed input stays.
- **yazi** (started with `y`): yazi moves to that folder.
- **helix** (also helix opened from yazi's search): `:cd` to that folder is
  typed into helix (Escape first, so you end up in normal mode).

## Needs (inside the boxes)

fish, tmux, helix, yazi (with `ya`), ripgrep, fd, fzf, bat, eza, file,
zoxide, htop. The box's terminfo has to know your terminal (`foot`).

## Tests

`.github/tests/run.sh` runs the three install commands in a throwaway home
and checks `dot`, then drives fish, tmux, yazi, helix and htop through their own tmux server: the `y` and `hx` wrappers,
search.yazi opening helix, the preview, the Alt+p popup from fish, yazi,
helix and helix opened from yazi, fish starting tmux, and htoprc. It changes
nothing in your real home. Run it where those tools are installed, which
means inside a box:

```sh
sh ~/.github/tests/run.sh
```
