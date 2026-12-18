#!/usr/bin/env bash
# Tests for pjump. Runs the core with bash, and the `p` function in zsh and bash.
# Usage: tests/run.sh   (needs git; zsh tests are skipped if zsh isn't installed)

here="$(cd "$(dirname "$0")/.." && pwd)"
PJ="$here/bin/pjump"
fails=0 passes=0

T="$(mktemp -d "${TMPDIR:-/tmp}/pjump-test.XXXXXX")"
T="$(cd "$T" && pwd -P)"
trap 'rm -rf "$T"' EXIT
export HOME="$T/home" XDG_CONFIG_HOME="$T/home/.config" XDG_STATE_HOME="$T/home/.state"
export NO_COLOR=1 PJUMP_FZF=0 GIT_CONFIG_GLOBAL="$T/gitconfig"
unset PJUMP_ROOTS PJUMP_DEPTH PJUMP_GIT_ONLY PJUMP_CD_FD
git config --file "$GIT_CONFIG_GLOBAL" user.email t@example.com
git config --file "$GIT_CONFIG_GLOBAL" user.name test
git config --file "$GIT_CONFIG_GLOBAL" init.defaultBranch main
mkdir -p "$HOME"
# Make the test's $PATH find pjump.
mkdir -p "$T/bin" && ln -s "$PJ" "$T/bin/pjump"
export PATH="$T/bin:$PATH"

ok()   { passes=$((passes + 1)); }
bad()  { fails=$((fails + 1)); printf 'FAIL: %s\n' "$*"; }
eq()   { [ "$2" = "$3" ] && ok || bad "$1: expected [$3], got [$2]"; }
has()  { case "$2" in *"$3"*) ok ;; *) bad "$1: [$2] lacks [$3]" ;; esac; }

repo() { mkdir -p "$1" && git -C "$1" init -q && git -C "$1" commit -q --allow-empty -m init; }

# Layout:
#   ~/gh/alpha (git, 2 changes)   ~/gh/beta-app (git)   ~/gh/notes (plain)
#   ~/gh/work/api (git)  ~/gh/work/web (git)   <- work is a group folder
#   ~/code/alpha (git, same name as ~/gh/alpha)  ~/code/zeta (git)
repo "$HOME/gh/alpha"; touch "$HOME/gh/alpha/a" "$HOME/gh/alpha/b"
repo "$HOME/gh/beta-app"
mkdir -p "$HOME/gh/notes"
repo "$HOME/gh/work/api"; repo "$HOME/gh/work/web"
repo "$HOME/code/alpha"; repo "$HOME/code/zeta"

# --- config and roots
out="$("$PJ" roots 2>&1)"; has "empty roots" "$out" "No project folders yet"
out="$("$PJ" foo 2>&1 </dev/null)"; has "no roots, no tty" "$out" "pjump setup"
"$PJ" roots add "$HOME/gh" ~/missing-dir >/dev/null 2>&1
eq "missing dir not added" "$(grep -c '^root=' "$XDG_CONFIG_HOME/pjump/config")" 1
"$PJ" roots add "$HOME/code" >/dev/null
"$PJ" roots add "$HOME/code/" >/dev/null
eq "dedupe" "$(grep -c '^root=' "$XDG_CONFIG_HOME/pjump/config")" 2
has "saved with ~" "$(cat "$XDG_CONFIG_HOME/pjump/config")" "root=~/gh"
out="$("$PJ" roots)"; has "roots list" "$out" "1  ~/gh"; has "roots list 2" "$out" "2  ~/code"

# --- completion list and scanning
names="$("$PJ" --complete | tr '\n' ' ')"
eq "scan" "$names" "alpha beta-app notes work/api work/web alpha zeta "
names="$(PJUMP_GIT_ONLY=1 "$PJ" --complete | tr '\n' ' ')"
eq "git_only" "$names" "alpha beta-app work/api work/web alpha zeta "
names="$(PJUMP_DEPTH=1 "$PJ" --complete | tr '\n' ' ')"
eq "depth 1" "$names" "alpha beta-app notes work alpha zeta "
names="$(PJUMP_ROOTS="~/code" "$PJ" --complete | tr '\n' ' ')"
eq "PJUMP_ROOTS" "$names" "alpha zeta "

# --- matching (core prints the path when not wrapped)
eq "exact" "$("$PJ" beta-app)" "$HOME/gh/beta-app"
eq "substring" "$("$PJ" BETA)" "$HOME/gh/beta-app"
eq "nested by basename" "$("$PJ" api)" "$HOME/gh/work/api"
eq "nested by path" "$("$PJ" work/web)" "$HOME/gh/work/web"
eq "letters in order" "$("$PJ" bapp)" "$HOME/gh/beta-app"
eq "number" "$("$PJ" 7)" "$HOME/code/zeta"
out="$("$PJ" alpha 2>&1 </dev/null)"; has "ambiguous lists both" "$out" "(~/code)"
out="$("$PJ" nope 2>&1)"; has "no match" "$out" "no project matches: nope"

# --- back
"$PJ" zeta >/dev/null; "$PJ" notes >/dev/null
eq "back from elsewhere goes to last" "$(cd "$HOME" && "$PJ" -)" "$HOME/gh/notes"
eq "back from inside goes to previous" "$(cd "$HOME/gh/notes" && "$PJ" -)" "$HOME/code/zeta"

# --- roots default / rm
"$PJ" roots default 2 >/dev/null
has "default" "$("$PJ" roots)" "1  ~/code"
"$PJ" roots default ~/gh >/dev/null

# --- new and clone
eq "new" "$("$PJ" new fresh 2>/dev/null)" "$HOME/gh/fresh"
[ -d "$HOME/gh/fresh/.git" ] && ok || bad "new made a repo"
eq "new --in" "$("$PJ" new other --in 2 2>/dev/null)" "$HOME/code/other"
out="$("$PJ" new fresh 2>&1)"; has "new existing" "$out" "already exists"
eq "clone" "$("$PJ" clone "$HOME/gh/beta-app/.git" 2>/dev/null)" "$HOME/gh/beta-app"
eq "clone dir --in" "$("$PJ" clone "file://$HOME/gh/beta-app/" copy --in ~/code 2>/dev/null)" "$HOME/code/copy"
[ -d "$HOME/code/copy/.git" ] && ok || bad "clone made a repo"

# --- status formatting
printf '## main...origin/main [ahead 2, behind 1]\n M x\n?? y\n' > "$T/st"
sed '$d' "$PJ" > "$T/lib.sh"
out="$(source "$T/lib.sh"; C_CYAN='' C_YEL='' C_GRN='' C_RED='' C_OFF=''; format_status "$T/st"; echo "$FMT")"
eq "status line" "$out" "main (2 changed) ↑2 ↓1"

# --- interactive list (needs `script` for a terminal)
if script -q /dev/null true </dev/null >/dev/null 2>&1; then
  out="$({ sleep 1; printf 'zeta\n'; sleep 1; } | script -q /dev/null "$PJ" 2>&1 | tr -d '\r')"
  has "list shows status" "$out" "(2 changed)"
  has "list shows groups" "$out" "~/code"
  has "list picks" "$out" "$HOME/code/zeta"
fi

# --- rm
"$PJ" roots rm ~/code >/dev/null
eq "rm" "$(grep -c '^root=' "$XDG_CONFIG_HOME/pjump/config")" 1
"$PJ" roots add ~/code >/dev/null

# --- shell functions actually change directory
for sh in bash zsh; do
  command -v "$sh" >/dev/null || { echo "skip: $sh not installed"; continue; }
  if [ "$sh" = zsh ]; then flags=-f; else flags=--norc; fi
  out="$("$sh" $flags -c 'eval "$(pjump init '"$sh"')"; cd /; p zeta; pwd' 2>&1)"
  eq "$sh: p cds" "$out" "$HOME/code/zeta"
  out="$("$sh" $flags -c 'eval "$(pjump init '"$sh"' --cmd go2)"; cd /; go2 api; pwd' 2>&1)"
  eq "$sh: --cmd" "$out" "$HOME/gh/work/api"
  out="$("$sh" $flags -c 'eval "$(pjump init '"$sh"')"; cd /; p nope; echo "status=$? pwd=$PWD"' 2>&1)"
  has "$sh: no match keeps dir" "$out" "status=1 pwd=/"
  out="$("$sh" $flags -c 'eval "$(pjump init '"$sh"')"; cd /; p roots; echo "pwd=$PWD"' 2>&1)"
  has "$sh: info commands print" "$out" "~/gh"; has "$sh: info keeps dir" "$out" "pwd=/"
done
out="$(bash --norc -c 'eval "$(pjump init bash)"; COMP_WORDS=(p ap); COMP_CWORD=1; _pjump_p_complete; printf "%s " "${COMPREPLY[@]}"')"
eq "bash completion" "$out" "work/api "

echo "$passes passed, $fails failed"
[ "$fails" -eq 0 ]
