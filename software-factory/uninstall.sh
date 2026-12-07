#!/usr/bin/env bash
# Remove this clone's installer links and generated Software Factory configuration.
set -euo pipefail
SF="$(cd "$(dirname "$0")" && pwd)"
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/software-factory"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/sf"

remove_link() {
  if [ -L "$2" ] && [ "$(readlink -n -- "$2" && printf .)" = "$1." ]; then
    rm -- "$2"
    echo "removed $2"
  elif [ -e "$2" ] || [ -L "$2" ]; then
    echo "skip: $2 is not this clone's link"
  fi
}
shopt -s nullglob
for f in "$SF"/claude/agents/*.md; do remove_link "$f" "$HOME/.claude/agents/$(basename "$f")"; done
for d in "$SF"/claude/skills/*/; do remove_link "${d%/}" "$HOME/.claude/skills/$(basename "$d")"; done
remove_link "$SF/bin/sf" "$HOME/.local/bin/sf"

for path in "${CODEX_HOME:-$HOME/.codex}/sf-worker.config.toml" "$CONF_DIR/config.sh" "$CONF_DIR/workers.md"; do
  if [ -e "$path" ] || [ -L "$path" ]; then
    rm -- "$path"
    echo "removed $path"
  fi
done
if rmdir -- "$CONF_DIR" 2>/dev/null; then echo "removed $CONF_DIR"; fi

if [ -e "$CONF_DIR/env" ] || [ -L "$CONF_DIR/env" ]; then echo "left $CONF_DIR/env"; fi
if [ -e "$STATE_DIR" ] || [ -L "$STATE_DIR" ]; then echo "left $STATE_DIR/"; fi
echo "left any worktrees on sf/* branches and the clone at $(dirname "$SF")"
