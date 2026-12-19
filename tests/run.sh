#!/bin/sh
# tests/run.sh: end-to-end checks of these dotfiles, meant to run inside a
# box (ghcr.io/itsgjohn/podman-image). Uses a throwaway HOME and its own
# tmux server; prints ok/FAIL per check and exits non-zero on failure.
set -u

repo=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
T=$(mktemp -d)
export HOME="$T/home" XDG_RUNTIME_DIR="$T/run" TERM=xterm-256color
unset XDG_CONFIG_HOME TMUX TMUX_PANE
mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$T/w/a" "$T/w/b" "$T/w/c" "$T/w/d" "$T/w/e" "$T/w/s/sub"
chmod 700 "$XDG_RUNTIME_DIR"
W=$T/w

fails=0
ok() { printf 'ok    %s\n' "$*"; }
bad() { printf 'FAIL  %s\n' "$*"; fails=$((fails + 1)); }
check() { d=$1; shift; if "$@"; then ok "$d"; else bad "$d"; fi; }

tm() { tmux -L test "$@"; }
pcmd() { tm display-message -p -t "$1" '#{pane_current_command}' 2>/dev/null; }
ppath() { tm display-message -p -t "$1" '#{pane_current_path}' 2>/dev/null; }
# until SECONDS COMMAND...: retry COMMAND every 0.2s
until_ok() {
    n=$(($1 * 5)); shift
    while [ "$n" -gt 0 ]; do
        if "$@"; then return 0; fi
        sleep 0.2; n=$((n - 1))
    done
    return 1
}
is_cmd() { [ "$(pcmd "$1")" = "$2" ]; }
is_path() { [ "$(ppath "$1")" = "$2" ]; }
shows() { tm capture-pane -p -t "$1" | grep -q -- "$2"; }
no_session() { ! tm has-session -t "=$1" 2>/dev/null; }
has_session() { tm has-session -t "=$1" 2>/dev/null; }
# helix_in PANE: helix runs in that pane (directly, or opened from yazi)
helix_in() {
    pid=$(tm display-message -p -t "$1" '#{pane_pid}' 2>/dev/null) || return 1
    hx_below "$pid" >/dev/null
}
hx_below() (
    for c in $(cat "/proc/$1/task/"*/children 2>/dev/null); do
        if [ "$(cat "/proc/$c/comm" 2>/dev/null)" = hx ]; then echo "$c"; return 0; fi
        hx_below "$c" && return 0
    done
    return 1
)
no_helix_in() { ! helix_in "$1"; }
helix_path() { pid=$(tm display-message -p -t "$1" '#{pane_pid}'); h=$(hx_below "$pid") && (cd "/proc/$h/cwd" && pwd -P); }
is_helix_path() { [ "$(helix_path "$1")" = "$2" ]; }
emit_cd() { ya emit-to "$1" cd "$2" 2>/dev/null; sleep 0.3; is_path main:1 "$2"; }
# yazi's status bar shows permissions; helix's and fzf's screens don't
yazi_ready() { shows "$1" '[-d]rw[-x]' && ! shows "$1" '[0-9]/[0-9] ─'; }
helix_quit() {
    tm send-keys -t "$1" Escape; tm send-keys -t "$1" -l ':q!'; tm send-keys -t "$1" Enter
    until_ok 10 no_helix_in "$1" && until_ok 10 yazi_ready "$1"
}
dump() { echo "---- pane $1"; tm capture-pane -p -t "$1" | grep -v '^[[:space:]]*$' | tail -15; echo "----"; }

echo "== tools"
for t in fish tmux hx yazi ya rg fd fzf bat eza file zoxide htop; do
    check "$t is installed" command -v "$t" >/dev/null
done

echo "== plain clone (what the installer does)"
F=$T/fresh
git clone -q "$repo" "$F"
for s in tmux-pick tmux-idle-kill tmux-popup hx-cwd fzf-bat-preview; do
    check ".local/bin/$s is executable" [ -x "$F/.local/bin/$s" ]
done
for d in mango noctalia foot; do
    check "no .config/$d (portable tools only)" [ ! -e "$F/.config/$d" ]
done
check "no dot script" [ ! -e "$F/.local/bin/dot" ]

echo "== working tree into ~ (tests the uncommitted files too)"
(cd "$repo" && git ls-files -c -o --exclude-standard -- .config .local | tar -cf - -T -) | (cd "$HOME" && tar -xf -)
for d in fish htop tmux yazi; do
    check ".config/$d is there" [ -d "$HOME/.config/$d" ]
done

echo "== PATH"
sys=/usr/local/bin:/usr/bin:/bin
for s in tmux-pick tmux-idle-kill tmux-popup hx-cwd fzf-bat-preview; do
    check "no system command is named $s" sh -c "! PATH=$sys command -v $s"
done
check "fish: ~/.local/bin first" fish -c 'test "$PATH[1]" = $HOME/.local/bin'

echo "== fish"
check "config loads, EDITOR=hx" fish -c 'test "$EDITOR" = hx'
check "y and hx functions load" fish -c 'functions -q y; and functions -q hx'

echo "== fzf-bat-preview"
i=1; while [ $i -le 40 ]; do echo "line $i"; i=$((i + 1)); done >"$W/s/lines.txt"
out=$(FZF_PREVIEW_LINES=12 "$HOME/.local/bin/fzf-bat-preview" "$W/s/lines.txt" 20 | sed 's/\x1b\[[0-9;]*m//g')
check "preview shows the matched line" sh -c 'printf "%s\n" "$1" | grep -q "line 20"' _ "$out"
check "preview starts above the match" sh -c 'printf "%s\n" "$1" | head -1 | grep -q "line 16"' _ "$out"

# search corpus
printf 'alpha\nbeta\n\n\n\n\nfind the needle here\n' >"$W/s/notes.txt"
echo "nothing" >"$W/s/sub/other.txt"

echo "== tmux"
tm -f "$HOME/.config/tmux/tmux.conf" new-session -d -s main -x 200 -y 50 -c "$W/a"
check "tmux starts with tmux.conf" has_session main
check "panes run fish" until_ok 10 is_cmd main:1 fish
check "Alt+p is bound" sh -c 'tmux -L test list-keys -T root M-p | grep -q tmux-popup'
check "copy mode uses vi keys" sh -c '[ "$(tmux -L test show -gwv mode-keys)" = vi ]'
check "y in copy mode copies" sh -c 'tmux -L test list-keys -T copy-mode-vi y | grep -q copy-selection'
check "copies go to the clipboard (OSC 52)" sh -c '[ "$(tmux -L test show -sv set-clipboard)" = on ]'
check "client-detached hook runs tmux-idle-kill" sh -c 'tmux -L test show-hooks -g client-detached | grep -q tmux-idle-kill'

echo "-- copy mode"
tm send-keys -t main:1 'echo copy-me-please' Enter
until_ok 5 shows main:1 '^copy-me-please'
tm copy-mode -t main:1
tm send-keys -t main:1 -X search-backward 'copy-me-please'
tm send-keys -t main:1 v; tm send-keys -t main:1 E; tm send-keys -t main:1 y
check "v, E, y copies the word into tmux's buffer" until_ok 5 sh -c '[ "$(tmux -L test show-buffer)" = copy-me-please ]'
tm send-keys -t main:1 C-u 'clear' Enter

origin_num() { tm display-message -p -t "$1" '#{pane_id}' | tr -d '%'; }

# popup ORIGIN_TARGET: open the popup for that pane in its own window
# (stands in for display-popup, which needs a real terminal client).
popup_open() {
    num=$(origin_num "$1")
    dir=$("$HOME/.local/bin/tmux-popup" start-dir "%$num" "$(ppath "$1")")
    tm new-window -d -n "pop$num" "\"$HOME/.local/bin/tmux-popup\" run '$num' '$dir'"
    until_ok 10 has_session "popup-$num" || return 1
    until_ok 10 is_cmd "=popup-$num:" fish
}
popup_client() { tm list-clients -F '#{client_name} #{session_name}' | awk -v s="popup-$1" '$2 == s { print $1 }'; }

echo "-- popup from fish, closed with Alt+p"
num=$(origin_num main:1)
check "popup opens" popup_open main:1
check "popup starts in the pane's folder" is_path "=popup-$num:" "$W/a"
tm send-keys -t "=popup-$num:" "cd $W/b" Enter
until_ok 5 is_path "=popup-$num:" "$W/b"
tm send-keys -t main:1 "echo half"
tm send-keys -K -c "$(popup_client "$num")" M-p
check "Alt+p closes and deletes the popup" until_ok 10 no_session "popup-$num"
check "fish moved to the popup's folder" until_ok 10 is_path main:1 "$W/b"
check "half-typed input kept" shows main:1 'echo half'
tm send-keys -t main:1 C-u

echo "-- popup from fish, closed with exit"
check "popup opens" popup_open main:1
tm send-keys -t "=popup-$num:" "cd $W/c; exit" Enter
check "exit deletes the popup" until_ok 10 no_session "popup-$num"
check "fish moved to the popup's folder" until_ok 10 is_path main:1 "$W/c"

echo "-- y (yazi) wrapper and popup"
tm send-keys -t main:1 "cd $W/a; y" Enter
check "y starts yazi" until_ok 15 is_cmd main:1 yazi
check "ya emit-to reaches yazi; tmux sees its folder" until_ok 15 emit_cd "$num" "$W/d"
check "popup opens from yazi" popup_open main:1
check "popup starts in yazi's folder" is_path "=popup-$num:" "$W/d"
tm send-keys -t "=popup-$num:" "cd $W/e" Enter
until_ok 5 is_path "=popup-$num:" "$W/e"
tm send-keys -K -c "$(popup_client "$num")" M-p
check "popup closes" until_ok 10 no_session "popup-$num"
check "yazi moved to the popup's folder" until_ok 10 is_path main:1 "$W/e"
tm send-keys -t main:1 q
check "yazi quits" until_ok 10 is_cmd main:1 fish
check "shell moved to yazi's folder" until_ok 5 is_path main:1 "$W/e"
is_cmd main:1 fish || dump main:1

echo "-- search.yazi"
tm send-keys -t main:1 C-u "cd $W/s; y" Enter
until_ok 15 is_cmd main:1 yazi
until_ok 15 emit_cd "$num" "$W/s"
until_ok 10 yazi_ready main:1
tm send-keys -t main:1 s
check "s opens file-name search" until_ok 10 shows main:1 '[0-9]/[0-9] ─'
sleep 1; tm send-keys -t main:1 -l notes
check "file-name search filters" until_ok 5 shows main:1 ' 1/[0-9] ─'
tm send-keys -t main:1 Enter
check "picked file opens in helix" until_ok 10 helix_in main:1
check "helix shows notes.txt" until_ok 5 shows main:1 'notes.txt'
helix_in main:1 || dump main:1
check "helix quits back to yazi" helix_quit main:1

tm send-keys -t main:1 S
check "S opens content search" until_ok 10 shows main:1 'fzf>'
sleep 1; tm send-keys -t main:1 -l needle
check "content search finds the line" until_ok 5 shows main:1 'notes.txt:7:find the needle'
tm send-keys -t main:1 Enter
check "match opens in helix" until_ok 10 helix_in main:1
check "helix is on line 7" until_ok 5 shows main:1 ' 7:1'
helix_in main:1 || dump main:1

echo "-- popup from helix opened by yazi"
check "popup opens" popup_open main:1
check "popup starts in helix's folder" is_path "=popup-$num:" "$W/s"
tm send-keys -t "=popup-$num:" "cd $W/b" Enter
until_ok 5 is_path "=popup-$num:" "$W/b"
tm send-keys -K -c "$(popup_client "$num")" M-p
check "popup closes" until_ok 10 no_session "popup-$num"
check "helix (not yazi) moved to the popup's folder" until_ok 10 is_helix_path main:1 "$W/b"
check "helix quits back to yazi" helix_quit main:1

tm send-keys -t main:1 C-s
check "Ctrl+s opens live ripgrep" until_ok 10 shows main:1 'rg>'
sleep 1; tm send-keys -t main:1 -l needle
check "live ripgrep finds the line" until_ok 5 shows main:1 'notes.txt:7:find the needle'
tm send-keys -t main:1 Enter
check "live ripgrep match opens in helix" until_ok 10 helix_in main:1
helix_in main:1 || dump main:1
check "helix quits back to yazi" helix_quit main:1
tm send-keys -t main:1 q
check "yazi quits" until_ok 10 is_cmd main:1 fish

echo "-- hx wrapper and popup"
tm send-keys -t main:1 C-u "cd $W/a; hx" Enter
check "hx starts helix" until_ok 15 is_cmd main:1 hx
until_ok 10 shows main:1 ' NOR '
tm send-keys -t main:1 Escape; tm send-keys -t main:1 -l ":cd $W/c"; tm send-keys -t main:1 Enter
check "helix :cd changes its folder" until_ok 10 is_path main:1 "$W/c"
check "popup opens from helix" popup_open main:1
check "popup starts in helix's folder" is_path "=popup-$num:" "$W/c"
tm send-keys -t "=popup-$num:" "cd $W/d" Enter
until_ok 5 is_path "=popup-$num:" "$W/d"
tm send-keys -K -c "$(popup_client "$num")" M-p
check "popup closes" until_ok 10 no_session "popup-$num"
check "helix moved to the popup's folder" until_ok 10 is_path main:1 "$W/d"
tm send-keys -t main:1 Escape; tm send-keys -t main:1 -l ":q"; tm send-keys -t main:1 Enter
check "helix quits" until_ok 10 is_cmd main:1 fish
check "shell moved to helix's folder" until_ok 5 is_path main:1 "$W/d"
is_cmd main:1 fish || dump main:1

echo "== session picker and idle closing"
# Terminals are panes of an outer tmux server ("term"); the sessions they
# open live on the test server, as they would on the default one.
O() { tmux -L term "$@"; }
TT=$T/tt; mkdir -p "$TT"
cat >"$TT/tmux" <<SH
#!/bin/sh
exec $(command -v tmux) -L test "\$@"
SH
chmod 755 "$TT/tmux"
open_term() { O new-session -d -s "$1" -x 150 -y 40 "env -u TMUX -u TMUX_PANE PATH=$TT:\$PATH fish -i"; }
clients_of() { tm list-clients -F '#{session_name}' | grep -c -x "$1"; }
tm kill-server 2>/dev/null
open_term t1
check "first terminal: no sessions yet, one starts at once" until_ok 15 sh -c '[ "$(tmux -L test list-sessions 2>/dev/null | wc -l)" -eq 1 ]'
first=$(tm list-sessions -F '#{session_name}' | head -1)
tm new-session -d -s popup-99
open_term t2
check "second terminal: picker lists the session" until_ok 15 sh -c 'tmux -L term capture-pane -p -t t2 | grep -q "^  $1:"' _ "$first"
check "picker leaves popup sessions out" sh -c '! tmux -L term capture-pane -p -t t2 | grep -q popup-99'
check "picker offers a new session" sh -c 'tmux -L term capture-pane -p -t t2 | grep -q "+ new session"'
O send-keys -t t2 -l "$first"; O send-keys -t t2 Enter
check "Enter attaches to the picked session" until_ok 10 sh -c '[ "$(tmux -L test list-clients -F "#{session_name}" | grep -c -x "$1")" -eq 2 ]' _ "$first"
open_term t3
until_ok 15 sh -c 'tmux -L term capture-pane -p -t t3 | grep -q "+ new session"'
O send-keys -t t3 -l project; O send-keys -t t3 Enter
check "typing a new name starts that session" until_ok 10 has_session project
O kill-session -t t2
sleep 1
check "closing one of two terminals keeps the session" has_session "$first"
tm send-keys -t "=project:" 'sleep 300' Enter
until_ok 5 is_cmd "=project:" sleep
O kill-session -t t3
sleep 1
check "closing a terminal with something running keeps the session" has_session project
O kill-session -t t1
check "closing the last terminal at a prompt closes the session" until_ok 5 no_session "$first"
open_term t4
until_ok 15 sh -c 'tmux -L term capture-pane -p -t t4 | grep -q "+ new session"'
O send-keys -t t4 -l project; O send-keys -t t4 Enter
check "the kept session can be picked again" until_ok 10 sh -c '[ "$(tmux -L test list-clients -F "#{session_name}")" = project ]'
O kill-server 2>/dev/null
tm kill-server 2>/dev/null

echo "== htop"
tm -f "$HOME/.config/tmux/tmux.conf" new-session -d -s main -x 200 -y 50 -c "$W/a"
cp "$HOME/.config/htop/htoprc" "$T/htoprc.before"
tm new-window -d -n htop htop
check "htop shows RES and the tree" until_ok 10 shows main:htop 'RES'
tm send-keys -t main:htop q
sleep 1
check "htop leaves htoprc alone when nothing changes" cmp -s "$T/htoprc.before" "$HOME/.config/htop/htoprc"

tm kill-server 2>/dev/null
echo
if [ "$fails" -eq 0 ]; then echo "all checks passed"; else echo "$fails check(s) failed"; fi
[ "$fails" -eq 0 ]
