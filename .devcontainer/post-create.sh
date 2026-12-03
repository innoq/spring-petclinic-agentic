#!/usr/bin/env bash
# Runs once when the dev container is created.
set -u

# The volumes are created as root.
sudo chown -R vscode /home/vscode/.claude /home/vscode/.m2

# Install Claude Code (native installer). Retry, downloads sometimes break off.
for attempt in 1 2 3; do
  curl -fsSL https://claude.ai/install.sh | bash && break
  echo "Claude Code download failed (attempt $attempt), retrying in 10 seconds..."
  sleep 10
done

# Graphviz (dot) for the mikado-graph skill, which renders its graphs with "dot -Tsvg".
sudo apt-get update -qq && sudo apt-get install -y -qq graphviz \
  || echo "Graphviz could not be installed"

# Chromium for the Playwright MCP server (.mcp.json), so Claude can browse the running app.
# Uses the Playwright version bundled with the pinned @playwright/mcp, so browser and server match.
PW_MCP=$(python3 -c 'import json; print(next(a for a in json.load(open(".mcp.json"))["mcpServers"]["playwright"]["args"] if a.startswith("@playwright/mcp")))')
npx -y -p "$PW_MCP" playwright install --with-deps chromium \
  || echo "Chromium for Playwright could not be installed"

# Skill plugins from .claude/settings.json, installed up front so Claude Code doesn't ask on first start.
# Updates come automatically later (autoUpdate in .claude/settings.json).
export PATH="$PATH:$HOME/.local/bin"
for mp in feststelltaste/agentic mattpocock/skills; do
  claude plugin marketplace add "$mp" || echo "Marketplace $mp could not be added"
done
for plugin in feststelltaste@feststelltaste mattpocock-skills@mattpocock; do
  claude plugin install "$plugin" --scope project || echo "Plugin $plugin could not be installed"
done

# Skip the first-run questions of Claude Code (terminal theme, trust for this folder)
# and approve the project's MCP servers from .mcp.json.
# Keeps existing values, only fills in what is missing.
python3 - "$PWD" <<'PY'
import json, os, sys
p = os.path.join(os.environ.get("CLAUDE_CONFIG_DIR", os.path.expanduser("~")), ".claude.json")
d = json.load(open(p)) if os.path.exists(p) else {}
d["hasCompletedOnboarding"] = True
d["theme"] = d.get("theme") or "auto"
proj = d.setdefault("projects", {}).setdefault(sys.argv[1], {})
proj["hasTrustDialogAccepted"] = True
servers = proj.setdefault("enabledMcpjsonServers", [])
if "playwright" not in servers:
    servers.append("playwright")
json.dump(d, open(p, "w"), indent=2)
PY
