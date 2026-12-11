---
name: issue-close
description: >-
  Use to finish a verified Linear issue: run the done-gate, set it to Done, tick the verified checklist, promote or close the parent, and leave a handoff for the next issue. Triggers on "close the issue", "mark as done", "wrap up this ticket", "fechar a issue". Never set Done or post a handoff by hand outside this skill.
allowed-tools: Read, Grep, Glob, Skill, Agent, mcp__plugin_linear_linear__*
argument-hint: "[issue-id]"
---

## Purpose

Close an issue whose work is done. Work not finished → use `issue-update`.

Read `context/linear.md` (plugin root, `../../context/linear.md` from here) before acting.

## Resolve the issue

1. Identifier from the argument. Absent → infer from the session context; still ambiguous → ask.
2. `get_issue` with relations: description (the checklist to diff against), state, parent, relations, labels, Project, attachments. Sub-issues too.
3. Kind: sub-issue (has a parent), parent (has sub-issues) or standalone.
4. Delivery evidence, only from what the user states or Linear records (a linked PR's status in the attachments), unless the organization's rules name another source. For a parent, the evidence is each sub-issue's.

## 1. Run issue-update

Invoke `issue-update <id>` (host without skill invocation: read and follow `../issue-update/SKILL.md`); it skips the state, the pointer back here and the project-update offer. At close, comment only on a deviation from the plan, a finding or a pending item.

## 2. Done-gate

Check each item against its source, never from memory, before any finalizing write.

Default criteria, unless the organization defines its own done-gate:

- Delivery evidence exists (§Resolve 4). For a parent, every sub-issue is Done, counting this one.
- The issue's checklist, diffed item by item against what shipped.

Report only failing or unverifiable items, with evidence, e.g. "Did not close ISSUE-1: no linked PR shows as merged."

- Failed or unverifiable item (`[?] <item>: no source available`) → do not close; use `issue-update` alone meanwhile. Never mark it ok or drop it. Close despite it only on the user's explicit word, and the issue comment records which item was overridden.

## 3. Identify the next issue

Usually the next open sibling under the same parent (its sub-issues), or an issue this one was blocking (its `blocked by` relation now clear).

Only an issue resolved with certainty counts. Ambiguous order, several candidates or none open → no next issue: say so in one line and skip §5. Never post a handoff on a probable issue or invent follow-up work.

## 4. Finalize the state

- Sub-issue: Done once it passed §2. If that makes every sibling Done, promote the parent per `States`, but only after the parent passes the §2 done-gate itself: fetch it and check its own checklist and criteria against their sources. An item that fails or cannot be verified → leave the parent as is, and report which item and why (`[?] <item>: no source available`).
- Standalone or parent: Done once it passed §2.
- Checklist: in the same write package, tick each item the done-gate verified (`- [ ]` → `- [x]` in the description). Never tick an unverified item.

## 5. Handoff comment on the next issue

Whatever the next issue needs goes in a comment on it, never only here. Use the organization's handoff format when it defines one; otherwise one comment opening with the origin (the closed issue's id) and one human sentence with the gist, then Agent notes with only what the next issue must honor:

- Decisions it inherits, with the reason in a clause.
- Calls this issue deferred to it, as obligations.
- Traps: a wrong precedent, a stale reference in its description, a constraint its brief does not know.
- Where the work landed: the linked PR, when there is one.

Nothing constrains the next issue → post nothing and say so. If its description contradicts the comment, apply the divergence gate of `issue-update` §2 to that description.

## 6. Delivery done

When the parent or standalone goes Done:

- Parent comment (parents only): one line linking the issue and follow-up issues.
- In a Project → offer `project-update`. Post only on a yes.

## Order and execution

`issue-update`, the done-gate, then the finalizing writes with no confirmation step: state on this issue and on the parent (only if it passed its gate), the handoff on the next issue, the parent comment. Ask only on genuine ambiguity (close vs slice, next issue). Honor partial requests ("don't comment on the next one"). The report names which issue received each comment (id and title).

If the organization's rules name a skill that consumes the handoff, end by offering it with the next issue's id. Otherwise end with the next issue's link.
