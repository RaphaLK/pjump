#!/usr/bin/env bash
# Install pjump into ~/.local/bin (or $PREFIX/bin) and set up your shell.
#   ./install.sh            from a clone of the repo
#   PREFIX=/usr/local ./install.sh
set -e

PREFIX="${PREFIX:-$HOME/.local}"
BIN="$PREFIX/bin"
src="$(cd "$(dirname "$0")" && pwd)/bin/pjump"
[ -f "$src" ] || { echo "install.sh: can't find bin/pjump next to this script" >&2; exit 1; }

mkdir -p "$BIN"
cp "$src" "$BIN/pjump"
chmod 755 "$BIN/pjump"
echo "Installed $BIN/pjump"

case ":$PATH:" in
  *":$BIN:"*) ;;
  *) echo "Note: $BIN isn't on your PATH yet. Add it in your shell's rc file:"
     echo "  export PATH=\"$BIN:\$PATH\"" ;;
esac

shell="$(basename "${SHELL:-bash}")"
case "$shell" in
  zsh) rc="$HOME/.zshrc" ;;
  bash) rc="$HOME/.bashrc" ;;
  *) echo "Add the line for your shell from the README to finish."; exit 0 ;;
esac
line="eval \"\$(pjump init $shell)\""

if [ -f "$rc" ] && grep -qF "pjump init" "$rc"; then
  echo "$rc already sets up pjump."
elif { : </dev/tty; } 2>/dev/null; then
  printf 'Add this line to %s? [Y/n] ' "$rc"
  read -r yn </dev/tty || yn=n
  case "$yn" in
    ''|y|Y|yes) printf '\n# pjump: jump to projects with `p`\n%s\n' "$line" >> "$rc"
                echo "Added. Open a new terminal, then run: p" ;;
    *) echo "Skipped. Add it yourself to use \`p\`:"; echo "  $line" ;;
  esac
else
  echo "Add this to $rc to use \`p\`:"
  echo "  $line"
fi
