# dotfiles

Configs for the host home directory. This repo is `~/.config` itself. The
terminal tools (fish, tmux, helix, yazi, htop and the search helpers) run
only inside boxes, which mount `$HOME` at the same path, so they read these
files from there. Nothing here needs them on the host.

## Install

The installer does this. By hand, on a fresh home:

```sh
cd ~/.config
git init
git remote add origin https://github.com/itsgjohn/dotfiles
git fetch origin
git checkout -b master origin/master   # move clashing files aside first
```

`.gitignore` ignores everything in `~/.config` except this repo's own
folders, so other programs' settings never show up in `git status`.

## PATH

The scripts live in `~/.config/bin`. It goes at the end of PATH, after the
system folders, so a script can never take the place of a system command;
none of them shares a name with one. `~/.local/bin` (pip, pipx, uv) stays.

- **Host (dash login shell):** `sh/path.sh` adds it. The installer sources
  it from `/etc/profile.d`, so everything started from the login session
  (mango, foot) has it.
- **Inside boxes (fish):** `fish/config.fish` adds it.

## What's here

| Path | What it does |
| --- | --- |
| `fish/` | Interactive shell inside boxes. Adds `~/.config/bin` to PATH, starts tmux, sets helix as editor, zoxide and fzf. |
| `fish/functions/y.fish` | `y`: yazi; the shell moves to yazi's folder when you quit. |
| `fish/functions/hx.fish` | `hx`: helix; the shell moves to helix's folder (after `:cd`) when it exits. |
| `fish/conf.d/tmux-popup.fish` | Shell side of the popup (see below). |
| `tmux/tmux.conf` | tmux, with Alt+p for the popup. Sessions close with their terminal. |
| `yazi/` | `s` file-name search, `S` content search, Ctrl+s live ripgrep (search.yazi). |
| `htop/htoprc` | One line per program, CPU %, memory %, RAM, tree view, sorted by RAM. |
| `bin/tmux-popup` | Opens and closes the popup and carries its folder back. |
| `bin/hx-cwd` | Runs helix and records its folder, for `hx`. |
| `bin/fzf-bat-preview` | Preview for content search. |
| `sh/path.sh` | Puts `~/.config/bin` on PATH for POSIX login shells (the host). |
| `foot/`, `mango/`, `noctalia/` | Terminal, compositor and shell configs. |

The host's shell is dash, and fish is only the interactive shell inside
boxes. All scripts are POSIX sh.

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

`tests/run.sh` copies the repo into a throwaway `~/.config`, checks the
ignore rules and PATH, and drives fish, tmux, yazi,
helix and htop through their own tmux server: the `y` and `hx` wrappers,
search.yazi opening helix, the preview, the Alt+p popup from fish, yazi,
helix and helix opened from yazi, fish starting tmux, and htoprc. Run it
where those tools are installed, for example inside the box image:

```sh
podman run --rm -v "$PWD:/dotfiles:ro" ghcr.io/itsgjohn/podman-image:test sh /dotfiles/tests/run.sh
```
