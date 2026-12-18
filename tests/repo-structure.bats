#!/usr/bin/env bats

# Structural invariants for the chezmoi-agents-starter skeleton.
# Run: bats tests/

setup() {
  ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  # chezmoi source root lives under home/ (see .chezmoiroot); the git root holds
  # repo meta (README, tests, CI). $SRC is the chezmoi-managed source path.
  SRC="$ROOT/home"
}

# --- Required files exist ---

@test "README.md exists" {
  [[ -f "$ROOT/README.md" ]]
}

@test ".chezmoiroot points the source root at home/" {
  [[ -f "$ROOT/.chezmoiroot" ]]
  grep -Fxq 'home' "$ROOT/.chezmoiroot"
}

@test ".chezmoi.toml.tmpl exists" {
  [[ -f "$SRC/.chezmoi.toml.tmpl" ]]
}

@test ".chezmoiignore exists" {
  [[ -f "$SRC/.chezmoiignore" ]]
}

@test "bootstrap.sh exists and is executable" {
  [[ -x "$ROOT/bootstrap.sh" ]]
}

@test "agents-source/AGENTS.md exists" {
  [[ -f "$SRC/agents-source/AGENTS.md" ]]
}

# --- Manifest consistency ---

@test "manifest.json is valid JSON" {
  python3 -m json.tool "$SRC/agents-source/manifest.json" > /dev/null
}

@test "manifest path_entries all point to existing files" {
  python3 - "$SRC" <<'PY'
import json, sys
from pathlib import Path
root = Path(sys.argv[1])
manifest = json.loads((root / "agents-source/manifest.json").read_text())
for entry in manifest.get("path_entries", []):
    assert (root / entry["source"]).exists(), f"Missing: {entry['source']}"
PY
}

@test "manifest codex_skills all point to existing skill dirs" {
  python3 - "$SRC" <<'PY'
import json, sys
from pathlib import Path
root = Path(sys.argv[1])
manifest = json.loads((root / "agents-source/manifest.json").read_text())
for name in manifest.get("codex_skills", []):
    d = root / "agents-source/skills" / name
    assert d.is_dir(), f"Missing skill dir: {name}"
    assert (d / "SKILL.md").exists(), f"Missing SKILL.md in {name}"
PY
}

# --- Symlink templates resolve ---

@test "all symlink_*.tmpl point to existing targets" {
  python3 - "$SRC" <<'PY'
import re, sys
from pathlib import Path
root = Path(sys.argv[1])
for tmpl in root.rglob("symlink_*.tmpl"):
    content = tmpl.read_text().strip()
    m = re.search(r'/agents-source/(.*)', content)
    if m:
        target = root / "agents-source" / m.group(1).strip().rstrip('"').rstrip("'")
        assert target.exists(), f"{tmpl.name} -> missing: {target}"
PY
}

# --- Agent configs are valid ---

@test "codex config.toml is valid TOML" {
  python3 -c "
try:
    import tomllib
except ModuleNotFoundError:
    import tomli as tomllib
tomllib.loads(open('$SRC/agents-source/codex/config.toml').read())
"
}

@test "agent JSON configs (Cursor, Gemini) are valid JSON" {
  for f in "$SRC"/agents-source/cursor/*.json "$SRC"/agents-source/gemini/*.json; do
    python3 -m json.tool "$f" > /dev/null
  done
}

@test "Gemini reads AGENTS.md as a context file, not just GEMINI.md" {
  python3 - "$SRC/agents-source/gemini/settings.json" <<'PY'
import json, sys
names = json.load(open(sys.argv[1]))["context"]["fileName"]
names = [names] if isinstance(names, str) else names
assert "AGENTS.md" in names, names
PY
}

@test "Cursor hooks call helpers by name behind a command -v guard" {
  python3 - "$SRC/agents-source/cursor/hooks.json" <<'PY'
import json, re, sys
hooks = json.load(open(sys.argv[1]))["hooks"]
for event, entries in hooks.items():
    for e in entries:
        cmd = e["command"]
        assert re.match(r"command -v (\S+) >/dev/null && \1 ", cmd), f"{event}: unguarded: {cmd}"
        assert not re.search(r"(^|\s)/", cmd), f"{event}: absolute path: {cmd}"
PY
}

# --- Skills ---

@test "every skill directory has a SKILL.md" {
  for d in "$SRC"/agents-source/skills/*/; do
    [[ -f "$d/SKILL.md" ]]
  done
}

@test "every SKILL.md has front matter naming its own directory" {
  python3 - "$SRC" <<'PY'
import re, sys
from pathlib import Path
for f in sorted(Path(sys.argv[1]).glob("agents-source/skills/*/SKILL.md")):
    text = f.read_text()
    m = re.match(r"---\n(.*?)\n---\n", text, re.S)
    assert m, f"{f}: no front matter block"
    fm = m.group(1)
    name = re.search(r"^name:\s*(\S+)\s*$", fm, re.M)
    assert name, f"{f}: front matter has no name:"
    assert name.group(1) == f.parent.name, f"{f}: name {name.group(1)!r} != dir {f.parent.name!r}"
    assert re.search(r"^description:", fm, re.M), f"{f}: front matter has no description:"
PY
}

# Only the four example skills are synced copies; a skill a fork adds itself
# has no upstream and needs no marker.
@test "shipped example skills carry the provenance marker" {
  for s in dispatch handoff linear-ticket stack; do
    f="$SRC/agents-source/skills/$s/SKILL.md"
    [[ -f "$f" ]] || continue
    grep -q 'synced from' "$f"
  done
}

# --- Hygiene ---

@test "no private SSH keys in repo" {
  ! find "$ROOT" -path "$ROOT/.git" -prune -o -name "id_*" ! -name "*.pub" -type f -print | grep .
}

@test "no .env files in repo" {
  ! find "$ROOT" -path "$ROOT/.git" -prune -o -name ".env" -type f -print | grep .
}

@test "bootstrap.sh has valid bash syntax" {
  bash -n "$ROOT/bootstrap.sh"
}

# --- chezmoiignore covers the payload tree + agent ephemeral state ---

@test ".chezmoiignore excludes the agents-source payload tree" {
  grep -Fxq 'agents-source' "$SRC/.chezmoiignore"
}

@test ".chezmoiignore excludes agent ephemeral dirs" {
  grep -q '.claude/sessions' "$SRC/.chezmoiignore"
  grep -q '.codex/sessions' "$SRC/.chezmoiignore"
  grep -Fxq '.copilot/config.json' "$SRC/.chezmoiignore"
  grep -Fxq '.copilot/session-state' "$SRC/.chezmoiignore"
  grep -Fxq '.gemini/oauth_creds.json' "$SRC/.chezmoiignore"
}

# --- tests/dry-run.sh answers the prompts .chezmoi.toml.tmpl actually asks ---

@test "dry-run answers every prompt in .chezmoi.toml.tmpl, by its exact text" {
  python3 - "$SRC/.chezmoi.toml.tmpl" "$ROOT/tests/dry-run.sh" <<'PY'
import re, sys
tmpl, script = (open(p).read() for p in sys.argv[1:])
prompts = re.findall(r'prompt(String|Bool)Once \. "\w+" "([^"]+)"', tmpl)
assert prompts, "no prompts found in .chezmoi.toml.tmpl"
for kind, text in prompts:
    if text.startswith("age recipient"):
        continue  # only asked when useAge is true; dry-run answers false
    flag = f'--prompt{kind} "{text}='
    assert flag in script, f"dry-run.sh does not answer: {flag}"
PY
}

# --- Docs are the product: relative links and #anchors must resolve ---

@test "relative links in the repo's markdown point at real files and headings" {
  python3 - "$ROOT" <<'PY'
import re, sys
from pathlib import Path
root = Path(sys.argv[1])

def slugs(md):
    # GitHub's heading anchors: lowercase, drop punctuation, spaces -> '-'.
    out, in_code = set(), False
    for line in md.read_text().splitlines():
        if line.startswith("```"):
            in_code = not in_code
        m = None if in_code else re.match(r"#{1,6}\s+(.*)", line)
        if m:
            t = re.sub(r"[`*_]", "", m.group(1).strip().lower())
            out.add(re.sub(r"[^\w\- ]", "", t).replace(" ", "-"))
    return out

bad = []
files = [p for p in root.rglob("*.md")
         if ".git" not in p.parts and "skills" not in p.relative_to(root).parts]
for md in files:
    text = re.sub(r"```.*?```", "", md.read_text(), flags=re.S)
    for target in re.findall(r"\]\(([^)\s]+)\)", text):
        if re.match(r"[a-z]+:", target):
            continue  # http(s), mailto, …
        path, _, anchor = target.partition("#")
        dest = (md.parent / path).resolve() if path else md
        if not dest.exists():
            bad.append(f"{md.relative_to(root)}: {target} (no such file)")
        elif anchor and dest.suffix == ".md" and anchor not in slugs(dest):
            bad.append(f"{md.relative_to(root)}: {target} (no such heading)")
assert not bad, "\n".join(bad)
PY
}
