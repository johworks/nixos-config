# OpenRig learning lab

Learn the existing tool before building the idea notebook. This is a local
OpenRig experiment with one researcher, an example idea, and a context pack.

For the everyday conversation and assignment paths, start with
[How to talk to OpenRig](INTERFACE.md).

For a development team with a lead, builder, and reviewer, see the
[wallpaper team](wallpaper/README.md).

OpenRig **0.6.11**, source commit
`379f0a0d106e65164c615818927267c2082ebcb4`, is pinned for this investigation.
The lab uses Node 24.14.1, tmux 3.6a from the repository's locked unstable
input, and Codex CLI 0.163.0. The researcher uses `gpt-6.1-sol`, the model
selected in John's existing Codex configuration when the lab was created.

## What we verified

On 18 October 2026, the local lab completed these checks:

| Check | Result |
| --- | --- |
| Install and native SQLite | Pinned npm package runs on this NixOS desktop with Node 24. |
| Intake retry | Submitting the same stream ID and body twice returned the same record and timestamp. |
| Classification | A manually supplied classification was saved under a lease. Retrying it returned `idempotency_violation` with the existing classification ID; it did not silently return success. |
| Agent pickup | A real Codex session read and claimed the assigned queue item after the daemon's nudge. |
| Context | Retrieving `notes-lab/notes.md#goal` returned only that Markdown section. |
| First result | The researcher wrote [a report](findings/first-experiment.md) and linked it from the queue closure. |
| Daemon restart | The idea, completed task/history, context, and report remained available after shutdown and restart. |
| Snapshot restore | The stopped seat was reported `resumed`; its prior conversation was visible, and it completed [a linked follow-up](findings/continuity.md) using the previous report. |
| Dashboard | The TUI rendered the live lab topology in a PTY. No desktop terminal window was opened. |

The follow-up brief supplied the earlier report's path. This demonstrates warm
restore and directed reuse, not independent discovery of relevant notes. A host
reboot, cold conversation, continuous classification loop, and phone capture
remain untested.

The largest open product questions are how new captures trigger processing,
when an idea merits an experiment, how relevant findings are selected, and how
the results become useful notebook pages. The CLI exposes lower-level tools
for much of this; those user-facing behaviors need a defined workflow and tests.

Two rough edges appeared. `doctor --spec rig.yaml` reports unhealthy because
Claude Code is absent even though the Codex-only seat works and spec conformance
passes. Installing the unused provider is not required by this lab. Restore
also emitted guidance-repair warnings; inspection afterward confirmed all five
named managed guidance blocks were present in the lab's `AGENTS.md`.

## Resuming the lab

Use the local launcher's help for commands. Keep the lab provider home and daemon state separate from the normal Codex account configuration. Save a snapshot before stopping the rig if the next run should resume its conversations. The first experiment and the separate wallpaper team provide the example assignments.

## Reading

- [Getting started](https://openrig.dev/docs/getting-started): the normal kernel
  and project-team workflow.
- [Coordination](https://openrig.dev/docs/coordination): observations,
  classification, queues, and handoffs.
- [Context](https://openrig.dev/docs/context): context packs, sections, and
  handover information.
- [Context engineering](https://openrig.dev/blog/how-my-agent-teams-find-their-way):
  making prior knowledge discoverable and tracing conclusions to evidence.
- [Source architecture](https://github.com/mvschwarz/openrig/blob/v0.6.11/ARCHITECTURE.md):
  daemon, adapters, API, and supported interfaces.
- [Official Codex configuration](https://learn.chatgpt.com/docs/config-file/config-reference):
  native provider settings used by the lab.

Use the installed command's `--help` when an example and a command disagree.
