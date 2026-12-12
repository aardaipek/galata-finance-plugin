#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

python3 - <<'PY'
import json
import os
import re
import sys
from pathlib import Path

root = Path.cwd()
errors = []

def fail(msg: str) -> None:
    errors.append(msg)

# 1. Validate JSON manifests
def load_json(rel_path: str):
    p = root / rel_path
    if not p.is_file():
        fail(f"Missing required file: {rel_path}")
        return None
    try:
        return json.loads(p.read_text(encoding="utf-8"))
    except Exception as exc:
        fail(f"Invalid JSON in {rel_path}: {exc}")
        return None

plugin = load_json(".claude-plugin/plugin.json")
if isinstance(plugin, dict):
    for key in ("name", "version", "description", "author", "repository", "homepage", "license", "keywords", "mcpServers", "skills"):
        if key not in plugin or not plugin[key]:
            fail(f".claude-plugin/plugin.json missing or empty field: {key}")
    if plugin.get("name") != "galata-finance":
        fail(f".claude-plugin/plugin.json name must be 'galata-finance', got {plugin.get('name')!r}")
    if plugin.get("mcpServers") != "./.mcp.json":
        fail(f".claude-plugin/plugin.json mcpServers must be './.mcp.json', got {plugin.get('mcpServers')!r}")
    if plugin.get("skills") != "./skills/":
        fail(f".claude-plugin/plugin.json skills must be './skills/', got {plugin.get('skills')!r}")

marketplace = load_json(".claude-plugin/marketplace.json")
if isinstance(marketplace, dict):
    for key in ("name", "owner", "metadata", "plugins"):
        if key not in marketplace or not marketplace[key]:
            fail(f".claude-plugin/marketplace.json missing or empty field: {key}")
    if marketplace.get("name") != "galata-finance":
        fail(f".claude-plugin/marketplace.json name must be 'galata-finance', got {marketplace.get('name')!r}")
    plugins = marketplace.get("plugins")
    if not isinstance(plugins, list) or not any(isinstance(p, dict) and p.get("name") == "galata-finance" for p in plugins):
        fail(".claude-plugin/marketplace.json plugins must include an entry named 'galata-finance'")

mcp = load_json(".mcp.json")
if isinstance(mcp, dict):
    servers = mcp.get("mcpServers")
    if not isinstance(servers, dict) or "galata-finance" not in servers:
        fail(".mcp.json must define mcpServers['galata-finance']")
    else:
        srv = servers["galata-finance"]
        if srv.get("type") != "http":
            fail(f".mcp.json galata-finance.type must be 'http', got {srv.get('type')!r}")
        if srv.get("url") != "https://api.galatafinance.com/api/v1/mcp":
            fail(f".mcp.json galata-finance.url mismatch: {srv.get('url')!r}")
        if "headers" in srv:
            fail(".mcp.json must not contain static headers (OAuth 2.1 remote HTTP only)")

# 2. Validate 5 core SKILL.md files
EXPECTED_SKILLS = [
    "portfoy-ozeti",
    "nakit-akisi",
    "piyasa-izleme",
    "hedef-takibi",
    "islem-yonet",
]

ALLOWED_TOOLS = {
    "get_portfolios",
    "get_portfolio_summary",
    "get_positions",
    "get_watchlist",
    "get_watchlist_notes",
    "list_transactions",
    "get_cashflow_summary",
    "list_recurring_services",
    "get_goal",
    "get_goal_progress",
    "get_live_quote",
    "get_fund_profile",
    "get_market_filings",
    "get_company_financials",
    "create_transaction",
    "update_transaction",
    "delete_transaction",
    "add_watchlist_item",
    "remove_watchlist_item",
    "create_goal",
    "update_goal",
    "list_agent_activity",
    "undo_agent_action",
}

tool_re = re.compile(r"\b(?:get|list|create|update|delete|add|remove|undo)_[a-z0-9_]+\b")
referenced_tools_skills = set()

for skill_name in EXPECTED_SKILLS:
    rel = f"skills/{skill_name}/SKILL.md"
    p = root / rel
    if not p.is_file():
        fail(f"Missing skill file: {rel}")
        continue
    text = p.read_text(encoding="utf-8")

    # YAML frontmatter check
    fm_match = re.match(r"^---\n(.*?)\n---\n", text, re.DOTALL)
    if not fm_match:
        fail(f"{rel}: missing valid YAML frontmatter")
    else:
        fm = fm_match.group(1)
        name_m = re.search(r"^name:\s*(.+?)\s*$", fm, re.MULTILINE)
        desc_m = re.search(r"^description:\s*(.+?)\s*$", fm, re.MULTILINE)
        if not name_m or not name_m.group(1).strip():
            fail(f"{rel}: frontmatter missing 'name'")
        elif name_m.group(1).strip().strip("\"'") != skill_name:
            fail(f"{rel}: frontmatter name '{name_m.group(1).strip()}' does not match directory '{skill_name}'")
        if not desc_m or not desc_m.group(1).strip():
            fail(f"{rel}: frontmatter missing 'description'")

    # SPK boundary check
    lower = text.lower()
    if "spk" not in lower or "yatırım tavsiyesi" not in lower:
        fail(f"{rel}: missing explicit SPK / 'yatırım tavsiyesi' boundary")

    # Prompt-injection defense check
    if "untrusted data" not in lower and "güvenilmez veri" not in lower:
        fail(f"{rel}: missing explicit prompt-injection defense ('untrusted data' / 'güvenilmez veri')")

    # Tool allowlist check
    found = set(tool_re.findall(text))
    unknown = found - ALLOWED_TOOLS
    if unknown:
        fail(f"{rel}: unknown MCP tool name(s): {sorted(unknown)}")
    referenced_tools_skills |= found

missing_from_skills = ALLOWED_TOOLS - referenced_tools_skills
if missing_from_skills:
    fail(f"Not all {len(ALLOWED_TOOLS)} MCP tools are covered across skills: missing {sorted(missing_from_skills)}")

# 3. Validate README.md tool references
readme_path = root / "README.md"
if not readme_path.is_file():
    fail("Missing README.md")
else:
    readme_text = readme_path.read_text(encoding="utf-8")
    readme_tools = set(tool_re.findall(readme_text))
    unknown_readme = readme_tools - ALLOWED_TOOLS
    if unknown_readme:
        fail(f"README.md: unknown MCP tool name(s): {sorted(unknown_readme)}")
    missing_readme = ALLOWED_TOOLS - readme_tools
    if missing_readme:
        fail(f"README.md: missing MCP tool(s) in documentation: {sorted(missing_readme)}")

# 4. Secret / token leak scan
SECRET_PATTERNS = [
    ("gf_mcp_ro_ token prefix", re.compile(r"gf_mcp_ro_")),
    ("OpenAI/Stripe-like sk- key", re.compile(r"\bsk-[A-Za-z0-9_-]{10,}")),
    ("GitHub ghp_ token", re.compile(r"\bghp_[A-Za-z0-9]{10,}")),
    ("JWT eyJ prefix", re.compile(r"\beyJ[A-Za-z0-9_-]{10,}")),
]

for dirpath, dirnames, filenames in os.walk(root):
    dirnames[:] = [d for d in dirnames if d not in (".git", "node_modules")]
    for fname in filenames:
        fpath = Path(dirpath) / fname
        rel = fpath.relative_to(root).as_posix()
        if rel == "scripts/verify.sh":
            continue
        try:
            content = fpath.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        for label, pat in SECRET_PATTERNS:
            if pat.search(content):
                fail(f"Secret leak detected ({label}) in {rel}")
        if "Bearer " in content:
            if rel == ".mcp.json":
                fail("Secret/header leak: 'Bearer ' is forbidden in .mcp.json")
            else:
                for line_no, line in enumerate(content.splitlines(), 1):
                    if "Bearer " in line and "${GALATA_MCP_TOKEN}" not in line:
                        fail(f"Potential hardcoded Bearer token in {rel}:{line_no}")

if errors:
    print("VERIFY FAILED:")
    for e in errors:
        print(f"  - {e}")
    sys.exit(1)

print("OK: .claude-plugin/plugin.json, .claude-plugin/marketplace.json, .mcp.json valid")
print(f"OK: {len(EXPECTED_SKILLS)} skills validated (frontmatter, SPK boundary, prompt-injection defense)")
print(f"OK: {len(ALLOWED_TOOLS)}/{len(ALLOWED_TOOLS)} MCP tools verified with zero unknown tool names")
print("OK: secret/token scan passed")
PY
