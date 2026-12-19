# dotfiles

The default configs for the terminal tools that run inside boxes: fish,
tmux, helix, yazi, htop and a few helper scripts. They are portable: no
desktop, compositor or terminal configs live here.

The layout mirrors a home folder (`.config/`, `.local/bin/`), because the
system uses this repo as the bottom layer of every box's `~/.config` and
`~/.local`:

| Layer | Where | Who writes it |
| --- | --- | --- |
| top | the box's own changes | anything you change inside that box |
| middle | your host `~/.config`, `~/.local` | you, on the host |
| bottom | this repo, `/usr/local/share/dotfiles` | root, with git |

A file in a higher layer hides the same file below it. So to change a
default for yourself, put your own copy in your host `~/.config` (or edit
it inside one box to change it for that box only). Nothing is shared
between boxes, and nothing a box does reaches the layers below it.

All scripts are POSIX sh. The host itself runs BusyBox ash and needs none
of these tools.

## Install

The installer clones this repo to `/usr/local/share/dotfiles`, owned by
root. By hand:

```sh
doas git clone https://github.com/itsgjohn/dotfiles /usr/local/share/dotfiles
```

## Changing the defaults

It is a plain git checkout owned by root, so use git through doas:

```sh
doas git -C /usr/local/share/dotfiles pull
doas git -C /usr/local/share/dotfiles commit -am 'tmux: bigger history'
doas git -C /usr/local/share/dotfiles push      # uses root's SSH key
```

Running boxes see the change straight away.

## What's here

| Path | What it does |
| --- | --- |
| `.config/fish/` | Interactive shell inside boxes. Puts `~/.local/bin` first on PATH, opens the tmux session picker, sets helix as editor, zoxide and fzf. |
| `.config/fish/functions/y.fish` | `y`: yazi; the shell moves to yazi's folder when you quit. |
| `.config/fish/functions/hx.fish` | `hx`: helix; the shell moves to helix's folder (after `:cd`) when it exits. |
| `.config/fish/conf.d/tmux-popup.fish` | Shell side of the popup (see below). |
| `.config/tmux/tmux.conf` | tmux: vi copy mode with the clipboard, Alt+p popup, closing idle sessions. |
| `.config/yazi/` | `s` file-name search, `S` content search, Ctrl+s live ripgrep (search.yazi). |
| `.config/htop/htoprc` | One line per program, CPU %, memory %, RAM, tree view, sorted by RAM. |
| `.local/bin/tmux-pick` | The session picker a new terminal opens. |
| `.local/bin/tmux-idle-kill` | Closes a session when its last terminal closes, if nothing runs in it. |
| `.local/bin/tmux-popup` | Opens and closes the popup and carries its folder back. |
| `.local/bin/hx-cwd` | Runs helix and records its folder, for `hx`. |
| `.local/bin/fzf-bat-preview` | Preview for content search. |
| `tests/run.sh` | The tests. |

## tmux sessions

A new terminal opens a picker (fzf) with "new session" and every session
that is still there:

- **Enter on a session** attaches to it.
- **Enter on "new session"**, or Esc, starts a new session.
- **Type a name** that matches nothing and press Enter: a new session with
  that name.

With no sessions at all, it starts one straight away.

Closing a terminal closes its session when every pane sits at a shell
prompt and no other terminal shows it. If something still runs (a build,
an editor), the session stays, and the picker offers it next time.

## Copying (vi copy mode)

Prefix then `[` enters copy mode. Move with vi keys, `v` starts a
selection, `Ctrl+v` makes it a rectangle, `y` copies and leaves. Copies go
to your desktop clipboard through the terminal (OSC 52), also from inside
a box. Mouse selections copy the same way.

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
zoxide, htop. The box's terminfo has to know your terminal.

## Tests

`tests/run.sh` drives fish, tmux, yazi, helix and htop through their own
tmux server in a throwaway home: the session picker and idle closing, copy
mode, the `y` and `hx` wrappers, search.yazi opening helix, the preview,
the Alt+p popup from fish, yazi, helix and helix opened from yazi, and
htoprc. It changes nothing in your real home. Run it inside a box:

```sh
sh /usr/local/share/dotfiles/tests/run.sh
```
