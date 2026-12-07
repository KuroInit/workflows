# Workflows

A workflow pairs an orchestrator with workers you can watch in separate Rex panes. The orchestrator coordinates the work; a human approves key steps before it moves on.

| Workflow | Folder | What it does |
|---|---|---|
| [Software Factory](software-factory/README.md) | `software-factory/` | Plans, codes, tests, and reviews changes. You approve pushes and PRs. |

## Install

```bash
git clone https://github.com/KuroInit/workflows && workflows/install.sh
```

The installer asks which flows to install. Use `--defaults` to install all flows without prompts. To install just one, run `workflows/<flow>/install.sh` and check that flow's README for prerequisites.

## Upgrade

```bash
git -C workflows pull && workflows/install.sh
```

If you're upgrading from the old Software Factory layout, reinstalling that flow re-points the installed links to `software-factory/`.

## Add a flow

Add a top-level folder with a `README.md` and an executable `install.sh` that accepts `--defaults` and is safe to re-run. Add a row to the table above.
