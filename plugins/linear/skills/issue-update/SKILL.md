---
name: issue-update
description: >-
  Use to record where a Linear issue stands: move its state short of closing (started, in review, blocked) and write the development-trail comment (decisions changed, findings, open questions). Triggers on "update the issue", "move to in review", "log this decision on the ticket", "atualizar a issue". For closing to Done use issue-close.
allowed-tools: Read, Grep, Glob, Agent, mcp__plugin_linear_linear__*
argument-hint: "[issue-id]"
---

## Purpose

Record the state of an issue and its development trail. `issue-close` calls this skill first, then finalizes.

Read `context/linear.md` (plugin root, `../../context/linear.md` from here) before acting.

## Resolve the issue

1. Identifier from the argument. Absent → infer from the session context; still ambiguous → ask.
2. `get_issue` with relations: description (the plan), state, parent, relations, attachments.
3. `list_comments` (follow replies) before writing: the trail may already hold the decision, and a handoff from an upstream issue may hold an obligation to report against.

## 1. State

Set the target state when it differs from the current one, in either direction, and name it in the report. The target comes from `States` in `context/linear.md`, using only its evidence.

Delivered or merged → Done belongs to `issue-close`: point to it and set nothing.

## 2. Development-trail comment

Content is what the plan did not foresee: decisions changed mid-flight (with the reason), findings (a wrong precedent, a missing field, a constraint the code imposes), open questions that need a human. Skip empty categories; never recap the issue. Files and identifiers go only in Agent notes.

Placement per "Where content goes": the issue comment holds the detail; a deviation affecting siblings or the delivery also gets a one-line parent comment linking it.

**Divergence gate.** A changed decision that alters something the parent issue or the agreed plan locked (a data shape, a business rule, a scope boundary): register it in the comment, tell the user what no longer matches, and offer to update the parent's description in Linear (the issue's own when it has no parent), showing the passage to change. Write only on a yes. Never edit the plan document.

## 3. Project update

When the parent belongs to a Project and its health changed, offer `project-update`. Post only on a yes.

## Execution

Honor partial requests ("only the state", "no comment"). When called from `issue-close`, skip §1's state write, the pointer to `issue-close` and §3: `issue-close` does them.
