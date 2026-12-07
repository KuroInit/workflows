#!/usr/bin/env bash
# Discover and run the installers in the top-level flow folders.
set -e
root=$(CDPATH= cd -- "$(dirname "$0")" && pwd)
shopt -s dotglob

found=0
for installer in "$root"/*/install.sh; do
  [ -f "$installer" ] || continue
  found=1
  if [ "${1:-}" != --defaults ] && [ -t 0 ]; then
    flow=${installer%/install.sh}
    read -r -p "Install ${flow##*/}? [Y/n] " answer
    case "$answer" in
      ''|[Yy]|[Yy][Ee][Ss]) ;;
      *) continue ;;
    esac
  fi
  "$installer" "$@"
done

if [ "$found" = 0 ]; then
  echo 'No flows found.' >&2
  exit 1
fi
