---
name: project-update
description: >-
  Use to compose and post a Linear Project update for people outside execution: what was delivered, what changed for the user, health (on track, at risk, off track), risks and next steps. Triggers on "post a project update", "status update on the project", "atualização do projeto". Confirms with the user before posting.
allowed-tools: Read, Agent, AskUserQuestion, mcp__plugin_linear_linear__*
argument-hint: "[project-name | issue-id]"
---

## Purpose

Post a Project update (`save_status_update`) that lets people outside execution (product, leadership, other teams) know where the Project stands.

Read `context/linear.md` (plugin root, `../../context/linear.md` from here) before acting.

## Resolve the Project

1. From the argument: a Project name, or an issue id (use its Project). Absent → infer from the session context.
2. `get_project` and `list_projects` when ambiguous. No Project resolves → ask; never create one here.
3. Read recent state: the Project's latest status updates (`get_status_updates`), its milestones, and the issues delivered or open since the last update.

## Compose

Follow the Writing rule:

- What was delivered and what changed for the user.
- Health: propose one with the reason; the user decides.
- Risks, next steps and pending items, linking follow-up issues.
- Milestone-level content goes here, naming the milestone, not in a milestone comment.
- No files, commits or implementation detail.

Nothing new since the last update → say so and post nothing.

## Confirm and post

Show the user the draft and the proposed health. Post only on a yes, adjusting as asked. Report the link. On failure, no retry that could duplicate the update.
