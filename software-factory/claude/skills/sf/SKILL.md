---
name: sf
description: Run the software factory on a request. This session becomes the orchestrator, which plans, dispatches the coder, tester and git agents into Rex panes, and reviews.
argument-hint: "What to build or fix (or: address comments on PR #N)"
disable-model-invocation: true
---

For this request, read `~/.claude/agents/orchestrator.md` and act as that orchestrator. Follow every rule in it, starting from **On start**.

Request: $ARGUMENTS

If this session isn't on the orchestrator model set in `~/.config/software-factory/config.sh` (`SF_ORCH_MODEL`), tell the user once (suggest `/model <that model>`) and then continue.
