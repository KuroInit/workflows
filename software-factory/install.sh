#!/usr/bin/env bash
# Interactive installer: pick the CLI and model for each worker, then link the factory into place.
#   ./install.sh             ask (previous answers are the defaults)
#   ./install.sh --defaults  no questions; reuse previous answers or built-in defaults
set -euo pipefail
SF="$(cd "$(dirname "$0")" && pwd)"
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/software-factory"
CONF="$CONF_DIR/config.sh"
ASK=1; [ "${1:-}" = "--defaults" ] && ASK=0
[ -t 0 ] || ASK=0

# Built-in defaults, overridden by the previous run's answers.
SF_ORCH_MODEL=opus;  SF_ORCH_EFFORT=high
SF_CODER_CLI=codex;  SF_CODER_MODEL=gpt-6.2-sol; SF_CODER_EFFORT=medium; SF_CODER_CMD=
SF_TESTER_CLI=codex; SF_TESTER_MODEL=gpt-6.2-sol; SF_TESTER_EFFORT=medium; SF_TESTER_CMD=
SF_REVIEWER_MODEL=sonnet; SF_REVIEWER_EFFORT=high
SF_GIT_MODEL=haiku
# shellcheck disable=SC1090
[ -f "$CONF" ] && . "$CONF"

ask() { # ask VAR "question"  -> free text, only for a custom command line
  local var="$1" cur="${!1}" ans
  [ "$ASK" = 1 ] || return 0
  read -r -p "$2 [$cur]: " ans || { echo; echo "aborted" >&2; exit 1; }
  [ -n "$ans" ] && printf -v "$var" '%s' "$ans"; return 0
}
pick() { # pick VAR "label" opt...  -> list you move through with up/down (or j/k) and Enter; starts on the current value
  local var="$1" label="$2" cur="${!1}" i sel=0 n key rest found=0; shift 2
  [ "$ASK" = 1 ] || return 0
  local opts=("$@")
  for i in "${!opts[@]}"; do [ "${opts[$i]}" = "$cur" ] && { sel=$i; found=1; }; done
  [ "$found" = 1 ] || [ -z "$cur" ] || { opts=("$cur" "${opts[@]}"); sel=0; } # keep a previous value that's not in the list
  n=${#opts[@]}
  printf '%s\n\033[?25l' "$label"
  while :; do
    for i in "${!opts[@]}"; do
      if [ "$i" = "$sel" ]; then printf '\033[2K  \033[36m›\033[0m \033[1m%s\033[0m\n' "${opts[$i]}"
      else printf '\033[2K    \033[2m%s\033[0m\n' "${opts[$i]}"; fi
    done
    IFS= read -rsn1 key || { echo "aborted" >&2; exit 1; }
    [ "$key" = $'\e' ] && { read -rsn2 rest; case "$rest" in '[A') key=k ;; '[B') key=j ;; esac; }
    case "$key" in
      k) sel=$(( (sel + n - 1) % n )) ;;
      j) sel=$(( (sel + 1) % n )) ;;
      '') break ;;
    esac
    printf '\033[%dA' "$n"
  done
  printf '\033[%dA\033[J\033[?25h%s \033[1m%s\033[0m\n' "$((n + 1))" "$label" "${opts[$sel]}"
  printf -v "$var" '%s' "${opts[$sel]}"
}
CLAUDE_MODELS=(opus fable sonnet haiku)
CLAUDE_EFFORTS=(low medium high xhigh max)
CODEX_EFFORTS=(low medium high xhigh max ultra) # shortcut: same list for every model; a few cheap models top out at max
PI_EFFORTS=(off minimal low medium high xhigh max)
pi_models() { # provider/model ids from pi's own list (only providers you've set up appear)
  command -v pi >/dev/null && pi --list-models </dev/null 2>/dev/null | awk 'NR > 1 && NF >= 2 { print $1 "/" $2 }'
}
codex_models() { # visible models from Codex's own catalog, so new ones show up without editing this file
  { command -v codex >/dev/null && command -v python3 >/dev/null && codex debug models 2>/dev/null | python3 -c '
import json, sys
print(" ".join(m["slug"] for m in json.load(sys.stdin)["models"] if m.get("visibility") == "list"))'; } \
    || echo "gpt-6.2-sol gpt-6.2-astra gpt-6-luna"
}
worker() { # worker CODER|TESTER  -> asks for that role's CLI, model, effort
  local R="$1" r; r=$(echo "$1" | tr 'A-Z' 'a-z')
  local cli="SF_${R}_CLI" prev
  prev="${!cli}"
  pick "$cli" "  CLI:" codex claude pi custom
  if [ "${!cli}" != "$prev" ]; then # switching CLI: previous model name won't apply
    printf -v "SF_${R}_EFFORT" medium # every CLI has medium; e.g. codex "ultra" is not a pi level
    case "${!cli}" in codex) printf -v "SF_${R}_MODEL" gpt-6.2-sol ;; claude) printf -v "SF_${R}_MODEL" sonnet ;; pi) printf -v "SF_${R}_MODEL" '%s' '' ;; esac
  fi
  case "${!cli}" in
    codex)  pick "SF_${R}_MODEL" "  $r model:" $(codex_models)
            pick "SF_${R}_EFFORT" "  $r effort:" "${CODEX_EFFORTS[@]}" ;;
    claude) pick "SF_${R}_MODEL" "  $r model:" "${CLAUDE_MODELS[@]}"
            pick "SF_${R}_EFFORT" "  $r effort:" "${CLAUDE_EFFORTS[@]}" ;;
    pi)     local pm; pm=$(pi_models) || true
            [ -n "$pm" ] || { echo "  pi isn't installed or has no models set up; run 'pi' once to log in, then re-run this." >&2; exit 1; }
            pick "SF_${R}_MODEL" "  $r model:" $pm
            pick "SF_${R}_EFFORT" "  $r thinking:" "${PI_EFFORTS[@]}" ;;
    custom) echo "  The task prompt is appended as the last argument. Use absolute paths (no ~)."
            ask "SF_${R}_CMD" "  $r command" ;;
    *) echo "unknown CLI for $r: ${!cli}" >&2; exit 1 ;;
  esac
}
cmd_for() { # cmd_for CODER|TESTER -> launch command for rex-teams spawn.lua
  local R="$1" cli m e c
  cli="SF_${R}_CLI"; m="SF_${R}_MODEL"; e="SF_${R}_EFFORT"; c="SF_${R}_CMD"
  case "${!cli}" in
    codex)  echo "$SF/bin/sf-run codex -p sf-worker -m ${!m} -c model_reasoning_effort=${!e}" ;;
    claude) echo "$SF/bin/sf-run claude --model ${!m} --effort ${!e} --permission-mode acceptEdits" ;;
    pi)     echo "$SF/bin/sf-run pi --model ${!m} --thinking ${!e}" ;;
    custom) [ -n "${!c}" ] || { echo "SF_${R}_CMD is empty" >&2; exit 1; }
            echo "$SF/bin/sf-run ${!c}" ;;
  esac
}

if [ "$ASK" = 1 ]; then
  echo "Software Factory setup. Up/down (or j/k) to move, Enter to choose. Each list starts on your current choice."
  trap 'printf "\033[?25h"' EXIT
  echo
  echo "Orchestrator (plans and reviews; always Claude Code):"
  pick SF_ORCH_MODEL "  model:" "${CLAUDE_MODELS[@]}"; pick SF_ORCH_EFFORT "  effort:" "${CLAUDE_EFFORTS[@]}"
  echo; echo "Coder (writes the code):"; worker CODER
  echo; echo "Tester (writes acceptance tests first, then checks the result):"; worker TESTER
  echo; echo "Reviewer (reviews the finished branch with fresh eyes; always Claude Code, for its review skills):"
  pick SF_REVIEWER_MODEL "  model:" "${CLAUDE_MODELS[@]}"; pick SF_REVIEWER_EFFORT "  effort:" "${CLAUDE_EFFORTS[@]}"
  echo; echo "Git agent (always Claude Code, so the push/PR permission gate works):"
  pick SF_GIT_MODEL "  model:" "${CLAUDE_MODELS[@]}"
  echo
fi

mkdir -p "$CONF_DIR"
{
  echo "# Written by $SF/install.sh. Re-run it to change these."
  for v in SF_ORCH_MODEL SF_ORCH_EFFORT SF_CODER_CLI SF_CODER_MODEL SF_CODER_EFFORT SF_CODER_CMD \
           SF_TESTER_CLI SF_TESTER_MODEL SF_TESTER_EFFORT SF_TESTER_CMD SF_REVIEWER_MODEL SF_REVIEWER_EFFORT SF_GIT_MODEL; do
    printf '%s=%q\n' "$v" "${!v}"
  done
} > "$CONF"

# The orchestrator reads this file for its launch commands. Paths are absolute because
# rex-teams splits commands on spaces and expands nothing.
cat > "$CONF_DIR/workers.md" <<EOF
# Software Factory workers (generated by install.sh; edit by re-running it)

Factory repo: \`$SF\`

| Role | Role file (put at the top of the task file) | \`command=\` |
|---|---|---|
| coder | \`$SF/roles/coder.md\` | \`$(cmd_for CODER)\` |
| tester | \`$SF/roles/tester.md\` | \`$(cmd_for TESTER)\` |
| reviewer | none (it runs as the \`reviewer\` agent) | \`$SF/bin/sf-run claude --agent reviewer --model $SF_REVIEWER_MODEL --effort $SF_REVIEWER_EFFORT --settings $SF/claude/settings.json\` |
| git | none (it runs as the \`git\` agent; put \`setup\`, \`commit\` or \`ship\` mode at the top of its task file) | \`$SF/bin/sf-run claude --agent git --model $SF_GIT_MODEL --effort low --settings $SF/claude/settings.json\` |
EOF

link() { # link SRC DST -> symlink, never replacing a real file
  mkdir -p "$(dirname "$2")"
  if [ -e "$2" ] && [ ! -L "$2" ]; then echo "skip: $2 exists and is not a symlink" >&2; return; fi
  ln -sfn "$1" "$2" && echo "linked $2"
}
for f in "$SF"/claude/agents/*.md; do link "$f" "$HOME/.claude/agents/$(basename "$f")"; done
for d in "$SF"/claude/skills/*/; do link "${d%/}" "$HOME/.claude/skills/$(basename "$d")"; done
link "$SF/bin/sf" "$HOME/.local/bin/sf"

# Copied, not linked: Codex writes machine-local state (hook trust hashes) into the profile it loads.
if [ "$SF_CODER_CLI" = codex ] || [ "$SF_TESTER_CLI" = codex ]; then
  dst="${CODEX_HOME:-$HOME/.codex}/sf-worker.config.toml"
  mkdir -p "$(dirname "$dst")"; rm -f "$dst"; cp "$SF/codex/sf-worker.config.toml" "$dst" && echo "copied $dst"
fi

echo "wrote $CONF and $CONF_DIR/workers.md"
command -v rex >/dev/null || echo "note: Rex not found; workers need it to open panes"
[ -d "$HOME/.agents/skills/rex-teams" ] || echo "note: rex-teams not installed: npx skills add -g -y campfireshuffle/rex-teams"
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) echo "note: add ~/.local/bin to PATH to run 'sf'";; esac
