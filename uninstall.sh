#!/usr/bin/env bash
# Discover and run the uninstallers in the top-level flow folders.
set -e
root=$(CDPATH= cd -- "$(dirname "$0")" && pwd)

flows=()
for folder in "$root"/*; do
  [ -f "$folder/uninstall.sh" ] || continue
  flows+=("${folder##*/}")
done

if [ "${#flows[@]}" = 0 ]; then
  echo 'No flows found.' >&2
  exit 1
fi

interactive=0
if [ "${1:-}" != --defaults ] && [ -t 0 ]; then
  interactive=1
  printf 'Flows found:\n'
  printf '  %s\n' "${flows[@]}"
fi

for flow in "${flows[@]}"; do
  if [ "$interactive" = 1 ]; then
    read -r -p "Uninstall $flow? [Y/n] " answer
    case "$answer" in
      ''|[Yy]|[Yy][Ee][Ss]) ;;
      *) continue ;;
    esac
  fi
  "$root/$flow/uninstall.sh" "$@"
done
