#!/usr/bin/env bash
#
# Tests for every plugin listed in the marketplaces (manifest parity, versions,
# $schema, SKILL.md frontmatter), plus the agents-specific checks
# (agents/*.md <-> codex/*.toml parity, orchestrate skill) and the linear-specific
# checks. Never touches the real ~/.codex.
#
#   bash scripts/test.sh

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${HERE}/.." && pwd)"
AGENTS_PLUGIN="${REPO_ROOT}/plugins/agents"
LINEAR_PLUGIN="${REPO_ROOT}/plugins/linear"

fail() { echo "FAIL: $1" >&2; exit 1; }

EXPECTED_TOMLS="builder.toml operator.toml researcher.toml reviewer.toml specialist.toml"

if ! command -v python3 >/dev/null 2>&1 || ! python3 -c 'import tomllib' >/dev/null 2>&1; then
  fail "python3 with tomllib (3.11+) is required to run this suite"
fi

# ============================================================================
# agents/*.md <-> codex/*.toml parity, and codex/*.toml validity
# ============================================================================

md_names="$(find "${AGENTS_PLUGIN}/agents" -maxdepth 1 -name '*.md' -exec basename {} .md \; | sort)"
toml_names="$(find "${AGENTS_PLUGIN}/codex" -maxdepth 1 -name '*.toml' -exec basename {} .toml \; | sort)"
[ "${md_names}" = "${toml_names}" ] || fail "agents/*.md and codex/*.toml name sets differ:
md:   $(tr '\n' ' ' <<<"${md_names}")
toml: $(tr '\n' ' ' <<<"${toml_names}")"

for f in ${EXPECTED_TOMLS}; do
  toml="${AGENTS_PLUGIN}/codex/${f}"
  [ -f "${toml}" ] || fail "missing codex/${f}"

  stem="${f%.toml}"
  python3 - "${toml}" "${stem}" <<'PY' || fail "${f} failed validation"
import sys, tomllib
path, stem = sys.argv[1], sys.argv[2]
with open(path, "rb") as fh:
    data = tomllib.load(fh)
missing = [k for k in ("name", "description", "model", "developer_instructions") if not str(data.get(k, "")).strip()]
if missing:
    sys.exit(f"{path}: missing/empty required key(s): {', '.join(missing)}")
if data["name"].lower() != stem:
    sys.exit(f"{path}: name {data['name']!r} does not match filename {stem}.toml")
PY
done
echo "PASS: agents/*.md <-> codex/*.toml parity and validity"

# ============================================================================
# marketplace parity, and per-plugin manifests for every listed plugin
#
# The portable manifests were validated by hand against the published Agent
# Plugins schema (https://agent-plugins.org/schemas/1.0.0/plugin.schema.json).
# Tests must be offline and deterministic, so this checks structure only, no
# network fetch: the exact $schema URL, a kebab-case `name`, a semver `version`,
# and that name/version match .claude-plugin/plugin.json.
# ============================================================================
python3 - "${REPO_ROOT}" <<'PY' || fail "marketplace/plugin check failed"
import json, os, re, sys
try:
    import yaml
except ImportError:
    yaml = None
    print("SKIP: PyYAML not importable, SKILL.md frontmatter not parsed as real YAML")
root = sys.argv[1]

SCHEMA_URL = "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json"
KEBAB_CASE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
SEMVER = re.compile(r"^\d+\.\d+\.\d+$")
errors = []

def load(rel):
    with open(f"{root}/{rel}") as f:
        return json.load(f)

claude_mp = load(".claude-plugin/marketplace.json")
codex_mp = load(".agents/plugins/marketplace.json")

if not SEMVER.fullmatch(claude_mp.get("metadata", {}).get("version", "")):
    errors.append("marketplace metadata.version is not semver")

claude_plugins = {p["name"]: p["source"] for p in claude_mp["plugins"]}
codex_plugins = {p["name"]: p["source"]["path"] for p in codex_mp["plugins"]}

if set(claude_plugins) != set(codex_plugins):
    sys.exit(f"plugin name sets differ: claude={sorted(claude_plugins)} codex={sorted(codex_plugins)}")

for name, claude_path in claude_plugins.items():
    if claude_path.rstrip("/") != codex_plugins[name].rstrip("/"):
        errors.append(f"path mismatch for '{name}': claude={claude_path!r} codex={codex_plugins[name]!r}")
        continue
    pdir = os.path.join(root, claude_path)
    missing = [rel for rel in (".claude-plugin/plugin.json", "plugin.json", "README.md", "README.pt-BR.md")
               if not os.path.isfile(os.path.join(pdir, rel))]
    if missing:
        errors.append(f"{name}: missing {', '.join(missing)}")
        continue
    with open(os.path.join(pdir, ".claude-plugin/plugin.json")) as f:
        claude_manifest = json.load(f)
    with open(os.path.join(pdir, "plugin.json")) as f:
        manifest = json.load(f)

    if manifest.get("$schema") != SCHEMA_URL:
        errors.append(f"{name}: $schema must be {SCHEMA_URL!r}, got {manifest.get('$schema')!r}")
    for label, m in (("portable", manifest), ("claude", claude_manifest)):
        if m.get("name") != name:
            errors.append(f"{name}: {label} manifest name {m.get('name')!r} does not match the marketplace entry")
        if not KEBAB_CASE.fullmatch(m.get("name", "")):
            errors.append(f"{name}: {label} manifest name is not kebab-case")
        if not SEMVER.fullmatch(m.get("version", "")):
            errors.append(f"{name}: {label} manifest version {m.get('version')!r} is not semver")
    if manifest.get("version") != claude_manifest.get("version"):
        errors.append(
            f"{name}: version mismatch: .claude-plugin={claude_manifest.get('version')!r} "
            f"portable={manifest.get('version')!r}"
        )
    if not manifest.get("extensions", {}).get("com.openai", {}).get("interface", {}).get("displayName"):
        errors.append(f"{name}: portable manifest lacks extensions.com.openai.interface.displayName")

    mcp = os.path.join(pdir, ".mcp.json")
    if os.path.isfile(mcp):
        with open(mcp) as f:
            if not json.load(f).get("mcpServers"):
                errors.append(f"{name}: .mcp.json has no mcpServers")

    # every skill: SKILL.md with frontmatter name == directory and a description
    skills_dir = os.path.join(pdir, "skills")
    if os.path.isdir(skills_dir):
        for skill in sorted(os.listdir(skills_dir)):
            path = os.path.join(skills_dir, skill, "SKILL.md")
            if not os.path.isfile(path):
                errors.append(f"{name}/{skill}: missing SKILL.md")
                continue
            with open(path) as f:
                m = re.match(r"^---\n(.*?)\n---\n", f.read(), re.S)
            if not m:
                errors.append(f"{name}/{skill}: missing frontmatter fence")
                continue
            if yaml:
                try:
                    fm = yaml.safe_load(m.group(1))
                except yaml.YAMLError as e:
                    errors.append(f"{name}/{skill}: frontmatter is not valid YAML: {e}")
                    continue
                if not isinstance(fm, dict):
                    errors.append(f"{name}/{skill}: frontmatter is not a YAML mapping")
                    continue
                for k, v in fm.items():
                    if not isinstance(v, str):
                        errors.append(f"{name}/{skill}: frontmatter {k!r} must be a string, got {type(v).__name__}")
            else:
                fm = {}
                for line in m.group(1).splitlines():
                    if ":" in line:
                        k, v = line.split(":", 1)
                        fm[k.strip()] = v.strip()
            if fm.get("name") != skill:
                errors.append(f"{name}/{skill}: frontmatter name {fm.get('name')!r} != directory")
            if not str(fm.get("description", "")).strip("'\""):
                errors.append(f"{name}/{skill}: frontmatter description is empty")

if errors:
    sys.exit("\n".join(errors))
print("marketplace/plugin check OK: " + ", ".join(sorted(claude_plugins)))
PY
echo "PASS: marketplace parity and plugin manifests/skills"

# ============================================================================
# orchestrate skill — frontmatter present, and its agent table matches the
# agents/*.md and codex/*.toml name fields exactly (no extras, no duplicates)
# ============================================================================
python3 - "${AGENTS_PLUGIN}/skills/orchestrate/SKILL.md" "${AGENTS_PLUGIN}/agents" "${AGENTS_PLUGIN}/codex" <<'PY' \
  || fail "orchestrate skill check failed"
import pathlib, re, sys, tomllib

skill_path, agents_dir, codex_dir = (pathlib.Path(a) for a in sys.argv[1:4])

text = skill_path.read_text()
m = re.match(r"^---\n(.*?)\n---\n(.*)$", text, re.S)
if not m:
    sys.exit(f"{skill_path}: missing frontmatter fence")
front, body = m.group(1), m.group(2)

frontmatter = {}
for line in front.splitlines():
    if ":" in line:
        key, value = line.split(":", 1)
        frontmatter[key.strip()] = value.strip()

if frontmatter.get("name") != "orchestrate":
    sys.exit(f"{skill_path}: frontmatter 'name' must be 'orchestrate', got {frontmatter.get('name')!r}")
description = (frontmatter.get("description") or "").strip("'\"")
if not description:
    sys.exit(f"{skill_path}: frontmatter 'description' is required and non-empty")

# Pull agent names from the "Request -> agent" table's second column.
table_names = []
for line in body.splitlines():
    line = line.strip()
    if not line.startswith("|") or not line.endswith("|"):
        continue
    cells = [c.strip() for c in line.strip("|").split("|")]
    if len(cells) != 2:
        continue
    if re.fullmatch(r"-+", cells[0]) and re.fullmatch(r"-+", cells[1]):
        continue  # header separator row
    if cells[0] == "Request" and cells[1] == "Agent":
        continue  # header row
    table_names.append(cells[1].strip("`"))

if not table_names:
    sys.exit(f"{skill_path}: could not find the Request -> agent table")

dupes = sorted({n for n in table_names if table_names.count(n) > 1})
if dupes:
    sys.exit(f"{skill_path}: duplicate agent name(s) in table: {dupes}")
skill_names = set(table_names)

md_names = set()
for md in agents_dir.glob("*.md"):
    fm_match = re.match(r"^---\n(.*?)\n---\n", md.read_text(), re.S)
    for line in fm_match.group(1).splitlines():
        if line.startswith("name:"):
            md_names.add(line.split(":", 1)[1].strip())

toml_names = set()
for toml in codex_dir.glob("*.toml"):
    with open(toml, "rb") as fh:
        toml_names.add(tomllib.load(fh)["name"])

if not (skill_names == md_names == toml_names):
    sys.exit(
        "agent name sets differ:\n"
        f"  skill table: {sorted(skill_names)}\n"
        f"  agents/*.md: {sorted(md_names)}\n"
        f"  codex/*.toml: {sorted(toml_names)}"
    )
PY
echo "PASS: orchestrate skill"

# ============================================================================
# linear plugin — shared context present, Linear tools namespaced for this plugin
# ============================================================================
[ -f "${LINEAR_PLUGIN}/context/linear.md" ] || fail "linear: missing context/linear.md"
# Claude Code names a plugin's MCP tools mcp__plugin_<plugin>_<server>__*; derive it
# from plugin.json and the .mcp.json server key.
MCP_PREFIX="$(python3 - "${LINEAR_PLUGIN}" <<'PY'
import json, sys
root = sys.argv[1]
with open(f"{root}/.claude-plugin/plugin.json") as f:
    plugin = json.load(f)["name"]
with open(f"{root}/.mcp.json") as f:
    servers = json.load(f)["mcpServers"]
if len(servers) != 1:
    sys.exit("expected exactly one server in .mcp.json")
print(f"mcp__plugin_{plugin}_{next(iter(servers))}__")
PY
)" || fail "linear: could not derive the MCP tool prefix"
for skill in issue-create issue-update issue-close project-update; do
  f="${LINEAR_PLUGIN}/skills/${skill}/SKILL.md"
  [ -f "${f}" ] || fail "linear: missing skills/${skill}/SKILL.md"
  grep '^allowed-tools:' "${f}" | grep -qF "${MCP_PREFIX}*" || fail "linear/${skill}: allowed-tools must include ${MCP_PREFIX}*"
done
echo "PASS: linear plugin"

# portable package discovers MCP servers in root mcp.json (streamable-http);
# Claude reads .mcp.json. Both must declare the same servers and URLs.
python3 - "${LINEAR_PLUGIN}" <<'PY' || fail "linear: mcp.json check failed"
import json, sys
root = sys.argv[1]
with open(f"{root}/mcp.json") as f:
    portable = json.load(f)
with open(f"{root}/.mcp.json") as f:
    claude = json.load(f)
if portable.get("$schema") != "https://agent-plugins.org/schemas/1.0.0/mcp.schema.json":
    sys.exit("mcp.json: wrong or missing $schema")
ps, cs = portable.get("mcpServers", {}), claude.get("mcpServers", {})
if "linear" not in ps:
    sys.exit("mcp.json: server 'linear' missing")
for name, srv in ps.items():
    if srv.get("type") != "streamable-http":
        sys.exit(f"mcp.json: server {name!r} must use type streamable-http")
if set(ps) != set(cs):
    sys.exit(f"mcp.json and .mcp.json server sets differ: {sorted(ps)} vs {sorted(cs)}")
for name, srv in cs.items():
    if srv.get("type") != "http":
        sys.exit(f".mcp.json: server {name!r} must use type http")
for name in ps:
    if ps[name].get("url") != cs[name].get("url"):
        sys.exit(f"mcp.json and .mcp.json url differ for {name!r}")
PY
echo "PASS: linear mcp.json parity"

# ============================================================================
# static checks
# ============================================================================
bash -n "${HERE}/test.sh" || fail "bash -n test.sh"
if command -v shellcheck >/dev/null 2>&1; then
  shellcheck "${HERE}/test.sh" || fail "shellcheck reported issues"
else
  echo "shellcheck not found, skipping"
fi
echo "PASS: static checks"

echo "ALL PASS"
