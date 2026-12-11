# Linear rules

Shared by the Linear skills. The organization's rules prevail over everything in this plugin, wherever they live and in whatever form: CLAUDE.md, AGENTS.md, a hook-injected text or any other instruction in the session. This plugin's rules complement them and decide only where they are silent.

## Fixed mechanics

- Compose first, then write. When the session delegates external writes, hand over one fully specified package (resolved states, bodies, target issues, relations). Ask only on genuine ambiguity.
- Resolve states from the team workflow (`list_issue_statuses`), never hardcoded. A default state the workflow lacks (e.g. in-review) → skip that step and say so in the report. A state the organization's rules name that is missing → ask.
- Read the current state first; skip the write if it is already right.
- Never create labels or states. Never delete issues: use Canceled or Duplicate.
- Dependencies are `blocked by` relations, never body text.
- Send only the filled `description` to `save_issue` and `save_project`; never pass `template`. To edit an existing description (ticking a checklist, correcting a passage), use `save_issue`'s `patch`; never resend the whole description.
- `get_issue` returns relations only with `includeRelations: true` and never returns sub-issues: list them with `list_issues` and `parentId`.
- Failed write: report the cause and which steps landed. No destructive retry.

## Kinds

- Parent: a delivery; its sub-issues are its slices.
- Sub-issue: has a parent.
- Standalone: no parent, no sub-issues; follows the parent's lifecycle.

## States (default)

Act only on events the user states or Linear records, such as a PR linked through Linear's integration (visible in the issue's attachments).

| Event | State |
|---|---|
| Work started | the team's started state |
| Review opened (user says so, or a linked PR is open) | the team's in-review state |
| Delivered (user says so, or a linked PR is merged) | the team's completed state, via `issue-close` |
| Blocked by another issue | not started plus a `blocked by` relation, no comment |
| Blocked by something external | not started plus a short comment saying why |

Evidence absent or conflicting → ask, never guess.

## Where content goes

Place content by who needs it, at the lowest level where it still holds; higher levels get a one-line summary linking the issue, never a copy.

| Level | For | Content |
|---|---|---|
| Issue comment | whoever works on or reviews this issue | deviation, technical decision, finding, pending item |
| Parent comment | sibling sub-issues, the whole delivery | scope change, decision that changes a sibling, delivery closing, new follow-up sub-issue |
| Project update | people outside execution | see `project-update` |

## Writing rule

Applies to issue bodies, comments and Project updates. Each text has two audiences, kept apart.

**For humans** (the body, the visible part of a comment, Project updates):

- Natural prose, pleasant to read once and understood. Concise: every sentence carries information; no filler, restated requests, generic statements or sign-offs. Decision plus reason, not the story.
- No fixed headings in comments and updates; lists only for parallel items.
- No machine-written punctuation: no colon or semicolon inside a running sentence, no em-dash or `--`, no arrows. Use a connective or split the sentence.
- Language follows the conversation. Code identifiers stay in English.
- No personal data: no names, e-mails, document numbers, salaries or résumé excerpts of people outside the workspace.

**For agents** (`Agent notes`, the collapsible last section of a body or comment: `>>> Agent notes` to open, `>>>` on its own line to close):

- As detailed and complete as the work needs, so an agent executes without asking: step by step, files and symbols (`file_path:line`), precedents to follow, business rules and edge cases, dependencies and links to other issues, commands to run and validate.
- Optimized for agents: lists, identifiers and links over prose. Every path and identifier real, never from memory.
- Detail for agents goes only here, never in the human text. A comment whose content is mainly for agents still opens with one human sentence and puts the rest in Agent notes.
