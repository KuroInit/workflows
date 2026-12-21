# Software Factory

Claude plans and reviews, a coding CLI of your choice (Codex by default) writes and tests, Claude does git, and you approve every push and PR. Each worker runs in its own Rex pane through [rex-teams](https://github.com/campfireshuffle/rex-teams), so you can watch them.

## Setup

Needs Rex, Claude Code, `gh` (logged in), and whichever worker CLI you pick. macOS for the waiting-on-you notifications.

```bash
npx skills add -g -y campfireshuffle/rex-teams   # once
git clone https://github.com/KuroInit/workflows && workflows/software-factory/install.sh
```

`install.sh` lets you pick each role's CLI, model and effort from lists (arrow keys or j/k, Enter), then links everything into place. Re-run it any time to change your answers; your previous answers are the defaults. `install.sh --defaults` skips the questions.

## Use

- `sf` in a Rex pane inside any repo, then describe the work. `sf` is linked into `~/.local/bin`, so that must be on your `PATH`.
- Or `/sf <request>` from a Claude session already open in a Rex pane. That session becomes the orchestrator on whatever model it's using, and it tells you if that isn't the model you configured.
- `/sf address comments on PR #N` reworks an existing PR.

## Upgrade

```bash
git -C workflows pull && workflows/software-factory/install.sh
```

An existing clone from before the rename still has its old folder name. Close any running Software Factory sessions before pulling: `sf` and `/sf` won't work between the pull and reinstall. Run the installer immediately after pulling and select Software Factory to repair the links:

```bash
git -C software-factory pull && software-factory/install.sh
```

Use your clone's folder name in both places if it differs.

Coming from the first version (an `alias sf=...` in your shell config and `~/.codex/sf-coder.config.toml` / `sf-tester.config.toml`): delete that alias and those two files. `bin/sf` and the shared `sf-worker` profile replace them.

## Roles and what you can change

| Role | Runs on | Default | Configurable | Instructions |
|---|---|---|---|---|
| orchestrator (plan, route, light review) | Claude Code | Opus, high effort | model, effort | `claude/agents/orchestrator.md` |
| coder | Codex, Claude Code, pi, or any CLI | pi classgw/gpt-6.2-sol, medium | CLI, model, effort | `roles/coder.md` |
| tester | Codex, Claude Code, pi, or any CLI | Codex gpt-6.3-astra, medium | CLI, model, effort | `roles/tester.md` |
| reviewer (full branch review) | Codex, Claude Code, pi, or any CLI | Codex gpt-6.3-astra, high | CLI, model, effort | `roles/reviewer.md` |
| git (worktree setup, commits, push + draft PR) | Claude Code | Haiku | model | `claude/agents/git.md` |

The orchestrator and git agent stay on Claude Code: they use Claude Code agent definitions, and the push/PR approval gate is a Claude Code permission file.

Coder, tester and reviewer instructions are plain Markdown in `roles/`. The orchestrator pastes the role file at the top of every task, so they work with any CLI. For a **custom** CLI, give the command that starts it interactively; rex-teams appends the task prompt as the last argument, and the worker must report back the way the task's rex-teams instructions say.

Your answers are saved in `~/.config/software-factory/config.sh`. The launch commands the orchestrator uses are generated into `~/.config/software-factory/workers.md`.

Skills the defaults use: ponytail and mattpocock-skills (grilling, tdd, code-review, pr, …). Without them the agents still run; they skip those steps.

## Flow

1. The orchestrator plans subtasks. You approve the plan, and you get a macOS notification whenever it's waiting on you.
2. The git agent creates one worktree per request (`../<repo>-wt/<slug>` on branch `sf/<slug>`, from a freshly fetched origin) and runs the repo's setup command there. Env files are copied in only if you approve them in the plan.
3. Each subtask runs in order:
   - **contract:** the tester writes failing tests from the acceptance check, before any code exists;
   - **code:** the coder makes them pass without editing them;
   - **verify:** the same tester runs the checks and exercises the real behaviour;
   - **light review** by the orchestrator (it reads the diff and the tester's report), then a git commit.

   Fix rounds 1–2 go back to the same coder, round 3 to a fresh one, then it asks you.
4. A fresh reviewer pane reviews the whole branch and reports findings; the orchestrator turns the ones worth fixing into subtasks. Then git pushes once and opens a **draft** PR. You mark it ready and you merge.
5. "Address comments on PR #N" reruns the same cycle on that PR's worktree. Worktrees for merged or closed PRs are removed the next time `sf` starts.

The plan, its progress and the worker task files live in `~/.local/state/sf/<repo>/<slug>/`, never in the repo. If the orchestrator crashes, start `sf` again in the repo and it offers to resume. No commit or PR carries Claude attribution.

Every pane shows its current step after its name, e.g. `↳ coder-2 · fix round 2`. Agents set it with `bin/sf-status`, which only changes the part after ` · ` so rex-teams' pane tree keeps working.

Tip: run the tester on a different model or vendor from the coder (re-run `install.sh`), so the two don't share blind spots.

## Human gate

`claude/settings.json` applies to `sf` and the git agent:
- **Prompts you:** `git push`, `merge`, `rebase`, `reset`, `gh pr create` and `gh pr ready`.
- **Denied:** `gh pr merge` and force-push.
- **No prompt:** `git commit`. The "only on `sf/*` branches" rule is enforced by `git.md`, not by permissions.

Don't start those sessions with `bypassPermissions`, because that skips the prompts. Codex workers run in `workspace-write` with network access (needed to report to Rex). All workers are told never to touch git, but only Codex's sandbox limits where they can write. [pi](https://github.com/badlogic/pi-mono) has no sandbox or approval prompts: a pi worker can run any command as you.

## Files

| In this repo | Installed as |
|---|---|
| `claude/agents/*.md`, `claude/skills/sf/` | symlinks in `~/.claude/agents/`, `~/.claude/skills/` |
| `bin/sf` | symlink `~/.local/bin/sf` |
| `codex/sf-worker.config.toml` | **copy** in `~/.codex/` (Codex writes machine-local state into it; re-run `install.sh` after editing) |
| `roles/*.md`, `bin/sf-run`, `bin/sf-status`, `claude/settings.json` | used in place (`sf-run` puts `bin/` on each worker's PATH so `sf-status` works) |

`bin/sf-run` starts each worker with your API keys, because rex-teams opens panes without your shell config:
- If `~/.config/software-factory/env` exists, it loads only that file (`KEY=value` lines; `chmod 600` it). That's faster and skips anything noisy in your shell startup.
- Otherwise it runs the worker through your login shell (`$SHELL -l -i`, for zsh and bash), so your usual startup files set the keys. Other shells run the worker directly.

Generated per machine: `~/.config/software-factory/{config.sh,workers.md}` and `~/.local/state/sf/`. To uninstall, run `software-factory/uninstall.sh` (or the top-level `uninstall.sh`). It removes the symlinks above that point into this clone, the Codex profile copy, `config.sh` and `workers.md`. It keeps `~/.config/software-factory/env`, `~/.local/state/sf/` and any `sf/*` worktrees. Delete those yourself if you want them gone.

## Not included

- A docs agent.
- Running subtasks in parallel (deliberately sequential: one worktree, one commit per subtask).
- An orchestrator or git agent on anything but Claude Code.
- Spawning on remote hosts (rex-teams limitation).
