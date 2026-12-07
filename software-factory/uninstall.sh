#!/usr/bin/env bash
# Remove this clone's installer links and generated Software Factory configuration.
set -euo pipefail
SF="$(CDPATH= cd -- "$(dirname "$0")" && pwd)"
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/software-factory"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/sf"

remove_link() {
  local source="$1" link="$2" legacy="$3" target
  if [ -L "$link" ]; then
    target="$(readlink -n -- "$link" && printf .)" || target=
    if [ "$target" = "$source." ] || [ "$target" = "$legacy." ] || [ "$link" -ef "$source" ]; then
      rm -- "$link"
      echo "removed $link"
      return
    fi
  fi
  if [ -e "$link" ] || [ -L "$link" ]; then
    echo "skip: $link is not this clone's link"
  fi
}
shopt -s nullglob
for f in "$SF"/claude/agents/*.md; do remove_link "$f" "$HOME/.claude/agents/${f##*/}" "${SF%/*}${f#"$SF"}"; done
for d in "$SF"/claude/skills/*/; do
  d="${d%/}"
  remove_link "$d" "$HOME/.claude/skills/${d##*/}" "${SF%/*}${d#"$SF"}"
done
remove_link "$SF/bin/sf" "$HOME/.local/bin/sf" "${SF%/*}/bin/sf"

conf="$CONF_DIR/config.sh"
shared=("${CODEX_HOME:-$HOME/.codex}/sf-worker.config.toml" "$conf" "$CONF_DIR/workers.md")
owner=
if [ -f "$conf" ]; then
  IFS= read -r owner < "$conf" || true
  case "$owner" in
    '# Written by '/*/install.sh.*) owner="${owner#\# Written by }"; owner="${owner%/install.sh.*}" ;;
    *) owner= ;;
  esac
fi
installer="$owner/install.sh"
if { [ -e "$conf" ] || [ -L "$conf" ]; } &&
   { [ -z "$owner" ] || { [ -e "$installer" ] && ! [ "$installer" -ef "$SF/install.sh" ] &&
                         ! [ "$installer" -ef "${SF%/*}/install.sh" ]; }; }; then
  echo "kept ${shared[*]}: installed by ${owner:-unknown installer}"
else
  for path in "${shared[@]}"; do
    if [ -e "$path" ] || [ -L "$path" ]; then
      rm -- "$path"
      echo "removed $path"
    fi
  done
fi
if rmdir -- "$CONF_DIR" 2>/dev/null; then echo "removed $CONF_DIR"; fi

if [ -e "$CONF_DIR/env" ] || [ -L "$CONF_DIR/env" ]; then echo "left $CONF_DIR/env"; fi
if [ -e "$STATE_DIR" ] || [ -L "$STATE_DIR" ]; then echo "left $STATE_DIR/"; fi
echo "left any worktrees on sf/* branches and the clone at $(dirname "$SF")"
