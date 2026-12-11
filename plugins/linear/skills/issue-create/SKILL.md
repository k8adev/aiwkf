---
name: issue-create
description: >-
  Use to create Linear issues: a delivery with its slices, a standalone issue, or a Project with milestones, from a plan or a list the user dictates. Triggers on "create issues", "open a ticket", "break this into issues", "criar issues no Linear". Writes titles, bodies, parents, sub-issues, relations and labels using the workspace templates and the team's conventions.
allowed-tools: Read, Grep, Glob, AskUserQuestion, Skill, Agent, mcp__plugin_linear_linear__*
argument-hint: "[plan-path | issue-id]"
---

## Purpose

Write well-formed Linear issues from a plan or from tasks the user dictates. The plan is already approved: write without a full-set confirmation and ask only on genuine ambiguity.

Read `context/linear.md` (plugin root, `../../context/linear.md` from here) before acting.

## Input

1. A plan or breakdown is available (a file the user points to, or in the conversation) → use it as the source.
2. Concrete tasks dictated by the user → confirm the list, author exactly that, invent no scope.
3. A feature still to be figured out → say this skill does not slice work. If the organization's rules define a planning skill, offer it; otherwise ask for the breakdown.

## Execution

Author everything first, then write in phases, since relations need the created ids:

1. Create the Project when confirmed (`save_project`), then its milestones (`save_milestone`).
2. Create the parent issue (when new).
3. Create the sub-issues under it (`parentId`), with Project and milestone.
4. Add the `blocked by` relations.

Report the totals ("5 issues, 4 relations, 0 failures") and the links.

## Authoring rules

- Before creating, `list_issues` for a matching issue to avoid duplicates.
- Title: readable by a non-technical person, no prefix or tag, no internal codenames. Name the surface in product terms.
- Assignee: every issue gets one. Default `me`, unless the user names someone.
- Labels: existing ones only, when the user asks or the issue plainly matches one; no title tags.
- Body: the template of the issue's kind, resolved as below.
- File paths and identifiers in a body must come from the plan or a read-only search, never from memory.
- Ordering ("B cannot start until A is done") is a `blocked by` relation on B. Independent issues get no relation. Check each issue's relations against the plan before handing off.
- A checklist lists only criteria specific to the issue, never standard practice.
- Diagrams: Linear renders Mermaid. Use one only when text alone is hard to follow, and let it replace the equivalent text.
- Superseded issues exist → confirm with the user, then mark them Canceled or Duplicate and create the new ones.
- Project and milestone: `list_projects`, propose the best fit, the user confirms. None fits → ask whether to create one. Create a Project or milestone only with the user's confirmation of every field.

## Templates

Resolve once per run for each kind (`project`, `parent`, `sub-issue`, `standalone`), in this order. `standalone` reuses the parent kind's resolution unless the organization's rules name one:

1. The organization's rules name a template → use it. Named but missing in the workspace → say so and ask.
2. `list_templates` with the team and the type (`issue` or `project`). Exactly one → use it. Several → ask which, once per kind, and reuse the answer for that kind for the rest of the run.
3. None → the generic structure. A Project has none: without a template it follows the Project rules (summary and description).

With a template: `get_template`, keep its headings and order, replace each guidance sentence with real content, never leave guidance text. Send only the filled `description`; never pass `template` to `save_issue` or `save_project`, which would also create the template's own sub-issues.

Generic structure (issues):

- `## Context`: why the issue exists and what changes for whoever uses it.
- `## Scope`: what is in and, when it prevents a wrong guess, what is out.
- `## Acceptance criteria`: `- [ ]` items specific to the issue.
- `>>> Agent notes`: per the Writing rule in `context/linear.md`; also expected at the end of a template body.

Drop sections with no real content. Section titles follow the writing rule's language.

## Project rules

For the `summary` and `description` of `save_project`, on top of the Writing rule's human part:

- `summary`: one sentence with what the Project delivers and for whom.
- Paragraphs for running ideas, bullets only for parallel items, numbers only when order matters.
- No links or mentions of issues, no milestone list, no code, routes or files, no personal data.
