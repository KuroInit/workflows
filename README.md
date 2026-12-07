# Workflows

A workflow pairs an orchestrator with workers you can watch in separate Rex panes. The orchestrator coordinates the work; a human approves key steps before it moves on.

| Workflow | Folder | What it does |
|---|---|---|
| [Software Factory](software-factory/README.md) | `software-factory/` | Plans, codes, tests, and reviews changes. You approve pushes and PRs. |

## Install

Check each flow's README for prerequisites before installing, whether you use the top-level installer or install a single flow.

```bash
npx skills add -g -y campfireshuffle/rex-teams   # once, for Software Factory
git clone https://github.com/KuroInit/workflows && workflows/install.sh
```

The installer lists the flows and asks which ones to install. Use `--defaults` to install all flows without prompts. To install just one, run `workflows/<flow>/install.sh`.

## Upgrade

```bash
git -C workflows pull && workflows/install.sh
```

An existing clone from before the rename still has its old folder name. Close any running Software Factory sessions before pulling: `sf` and `/sf` won't work between the pull and reinstall. Run the installer immediately after pulling and select Software Factory to repair the links:

```bash
git -C software-factory pull && software-factory/install.sh
```

Use your clone's folder name in both places if it differs.

## Uninstall

Run `workflows/uninstall.sh` to choose which flows to uninstall. Use `--defaults` to uninstall all flows without prompts. To uninstall just one, run `workflows/<flow>/uninstall.sh`. Each flow's uninstaller removes the files its installer creates (see the flow's README for the list) and leaves your clone in place.

## Add a flow

Add a top-level folder with a `README.md` and an executable `install.sh` that accepts `--defaults` and is safe to re-run. Add a row to the table above. A flow can also include an executable `uninstall.sh` that accepts `--defaults` and is safe to re-run. The top-level uninstaller picks it up automatically.
