# linear

[![Sponsor](https://img.shields.io/badge/Sponsor-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/k8adev)

[Português](README.pt-BR.md)

Skills for the Linear issue lifecycle, built for a continuous development flow where humans and agents work in harmony. They run on Claude Code and Codex.

## Skills

| Skill | Use when |
|---|---|
| `issue-create` | Creating a delivery with its slices, a standalone issue or a Project, from a plan or a list |
| `issue-update` | Moving an issue's state short of closing and writing the development-trail comment |
| `issue-close` | Finishing a verified issue: done-gate, Done, parent promotion, handoff to the next issue |
| `project-update` | Posting a Project update with health (on track, at risk, off track), after confirming with you |

## Install

**Claude Code**

```
/plugin marketplace add k8adev/aiwkf
/plugin install linear@aiwkf
```

**Codex**

```
codex plugin marketplace add k8adev/aiwkf
codex plugin add linear@aiwkf
```

The plugin bundles the MCP server of [Linear](https://mcp.linear.app/mcp). Authenticate it on first use.

For the agent to reach for the skills without you calling them, paste this instruction into your CLAUDE.md or AGENTS.md.

```
When working with tasks in Linear, use the linear plugin's skills. Use issue-create to create issues, issue-update to change state or record progress, issue-close to finish an issue and project-update to post a Project update.
```

## Defaults

If your organization defines nothing, the plugin decides on its own. To write an issue, it first looks for a team template in Linear and asks which one to use when it finds more than one. If there is none, it uses a simple structure with context, scope, acceptance criteria and notes for agents.

An issue's state only changes when you say so or when Linear itself records something, like a pull request linked through its integration. Everything is written in the language of the conversation.

## Customization

Put your organization's rules in CLAUDE.md, AGENTS.md or inject them through a hook, in whatever form suits you. They prevail over this plugin, and the plugin fills the gaps where they are silent.

## Limits

The skills write straight to Linear, without asking for confirmation when what you want is clear. The exception is anything that changes text other people read. Before editing an issue's description, the skill shows the passage and asks, and a Project update only goes out after your confirmation.

If you already have a Linear MCP connected, the plugin's own server runs alongside it and Linear shows up twice. The skills always use the plugin's.

On Codex, the plugin finds the skills and the server on its own. If the Linear tools don't show up, add the server to your Codex config.
