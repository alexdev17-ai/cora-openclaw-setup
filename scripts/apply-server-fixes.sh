#!/usr/bin/env bash
# apply-server-fixes.sh — One-shot script to fix all CORA outstanding issues
# Run on Hetzner server as the cora user.
#
# Fixes applied:
#   1. Update OpenClaw v2026.3.7 -> latest (fixes DEVIL cross-agent spawn, cron deadlocks, compaction)
#   2. maxConcurrentRuns 6 -> 2 (fixes cron race condition / data lag)
#   3. Install Lossless Claw plugin (DAG-based memory, prevents context window overflow)
#   4. Configure Lossless Claw (summary model, session exclusions, idle reset)
#   5. Add session idle reset (7-day window for long-lived LCM sessions)
#
# After running: send CORA the Telegram message in scripts/cora-new-rules.txt

set -euo pipefail

CONFIG="$HOME/.openclaw/openclaw.json"
BACKUP="$HOME/.openclaw/openclaw.json.bak-$(date +%Y%m%d-%H%M%S)"

echo "=== CORA Server Fix Script ==="
echo "Date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo ""

# ── Pre-flight checks ──────────────────────────────────────────────
echo "[1/7] Pre-flight checks..."

if ! command -v openclaw &>/dev/null; then
    echo "ERROR: openclaw not found in PATH"
    exit 1
fi

CURRENT_VERSION=$(openclaw --version 2>/dev/null || echo "unknown")
echo "  Current OpenClaw version: $CURRENT_VERSION"

if [ ! -f "$CONFIG" ]; then
    echo "ERROR: Config not found at $CONFIG"
    exit 1
fi

echo "  Config found: $CONFIG"
echo ""

# ── Backup ──────────────────────────────────────────────────────────
echo "[2/7] Backing up config..."
cp "$CONFIG" "$BACKUP"
echo "  Saved to: $BACKUP"
echo ""

# ── Update OpenClaw ─────────────────────────────────────────────────
echo "[3/7] Updating OpenClaw to latest..."
echo "  This fixes:"
echo "    - cross-agent subagent spawns (DEVIL sessions_spawn) [PR #40176]"
echo "    - cron isolated lane deadlocks [PR #45459]"
echo "    - compaction token count sanity check [PR #28347]"
echo "    - persona/language continuity in compaction summaries [PR #10456]"
echo ""
npm update -g openclaw@latest
NEW_VERSION=$(openclaw --version 2>/dev/null || echo "unknown")
echo "  Updated to: $NEW_VERSION"
echo ""
echo "  Running doctor --fix (required for v2026.3.8+ cron storage migration)..."
openclaw doctor --fix 2>/dev/null || echo "  (doctor --fix not available or nothing to fix)"
echo ""

# ── Patch config ────────────────────────────────────────────────────
echo "[4/7] Patching openclaw.json..."

python3 - "$CONFIG" << 'PYEOF'
import json, sys, copy

config_path = sys.argv[1]

with open(config_path) as f:
    cfg = json.load(f)

original = json.dumps(cfg, sort_keys=True)
changes = []

# Fix 0: Add subagents.allowAgents to CORA (enables sessions_spawn for DEVIL etc.)
agents_list = cfg.get("agents", {}).get("list", [])
for agent in agents_list:
    if agent.get("id") == "cora":
        if "subagents" not in agent:
            agent["subagents"] = {
                "allowAgents": ["scout-lit", "scout-data", "analyst", "devil", "patent"]
            }
            changes.append("agents.cora.subagents.allowAgents: added all 5 sub-agents")
        elif "devil" not in agent.get("subagents", {}).get("allowAgents", []):
            agent["subagents"]["allowAgents"] = ["scout-lit", "scout-data", "analyst", "devil", "patent"]
            changes.append("agents.cora.subagents.allowAgents: updated to include devil")
        break

# Fix 1: maxConcurrentRuns 6 -> 2
if cfg.get("cron", {}).get("maxConcurrentRuns", 2) > 2:
    cfg["cron"]["maxConcurrentRuns"] = 2
    changes.append("cron.maxConcurrentRuns: 6 -> 2")

# Fix 2: Add session idle reset (7 days) for Lossless Claw compatibility
if "session" not in cfg:
    cfg["session"] = {}
session = cfg["session"]
if "reset" not in session:
    session["reset"] = {}
session["reset"]["mode"] = "idle"
session["reset"]["idleMinutes"] = 10080  # 7 days
# Keep existing scope if set
if "scope" not in session:
    session["scope"] = "per-sender"
changes.append("session.reset: idle @ 7 days (for LCM)")

# Fix 3: Add Lossless Claw plugin config
if "plugins" not in cfg:
    cfg["plugins"] = {}
plugins = cfg["plugins"]

if "slots" not in plugins:
    plugins["slots"] = {}
plugins["slots"]["contextEngine"] = "lossless-claw"
changes.append("plugins.slots.contextEngine: lossless-claw")

if "entries" not in plugins:
    plugins["entries"] = {}
plugins["entries"]["lossless-claw"] = {
    "enabled": True,
    "config": {
        "freshTailCount": 32,
        "contextThreshold": 0.75,
        "incrementalMaxDepth": -1,
        "summaryProvider": "openrouter",
        "summaryModel": "openrouter/anthropic/claude-3-5-haiku",
        "ignoreSessionPatterns": [
            "agent:*:cron:**"
        ],
        "statelessSessionPatterns": [
            "agent:*:subagent:**"
        ],
        "skipStatelessSessions": True
    }
}
changes.append("plugins.entries.lossless-claw: full config added")

# Fix 4: Update meta version stamp
cfg["meta"]["lastTouchedAt"] = "2026-03-18T17:00:00.000Z"
cfg["meta"]["lastTouchedVersion"] = "2026.3.13"

if json.dumps(cfg, sort_keys=True) == original:
    print("  No changes needed (config already up to date)")
else:
    with open(config_path, "w") as f:
        json.dump(cfg, f, indent=2)
        f.write("\n")
    print(f"  Applied {len(changes)} changes:")
    for c in changes:
        print(f"    - {c}")

PYEOF
echo ""

# ── Install Lossless Claw plugin ───────────────────────────────────
echo "[5/7] Installing Lossless Claw plugin..."
if openclaw plugins list 2>/dev/null | grep -q "lossless-claw"; then
    echo "  Already installed, updating..."
    openclaw plugins update @martian-engineering/lossless-claw 2>/dev/null || \
        openclaw plugins install @martian-engineering/lossless-claw
else
    openclaw plugins install @martian-engineering/lossless-claw
fi
echo ""

# ── Restart OpenClaw ────────────────────────────────────────────────
echo "[6/7] Restarting OpenClaw..."
systemctl --user restart openclaw
sleep 5

if systemctl --user is-active openclaw &>/dev/null; then
    echo "  OpenClaw is running"
else
    echo "  WARNING: OpenClaw failed to start!"
    echo "  Check logs: journalctl --user -u openclaw --since '2 minutes ago'"
    echo ""
    echo "  If it fails due to config, restore backup:"
    echo "    cp $BACKUP $CONFIG"
    echo "    systemctl --user restart openclaw"
    exit 1
fi
echo ""

# ── Verify ──────────────────────────────────────────────────────────
echo "[7/7] Verification..."
echo ""

echo "  OpenClaw version:"
openclaw --version 2>/dev/null || echo "  (could not get version)"
echo ""

echo "  Health check:"
curl -sf http://127.0.0.1:18789/healthz 2>/dev/null && echo "" || echo "  (health endpoint not responding yet — may need a moment)"
echo ""

echo "  Doctor:"
openclaw doctor 2>/dev/null || echo "  (doctor command not available)"
echo ""

echo "  Recent cron runs:"
openclaw cron runs --last 5 2>/dev/null || echo "  (no cron runs yet)"
echo ""

echo "  Lossless Claw status:"
openclaw plugins list 2>/dev/null | grep -i "lossless" || echo "  (check manually: openclaw plugins list)"
echo ""

echo "  Agent sessions:"
openclaw sessions --agent cora 2>/dev/null || echo "  (check manually)"
echo ""

# ── Next steps ──────────────────────────────────────────────────────
echo "=== DONE ==="
echo ""
echo "Next steps:"
echo "  1. Verify DEVIL can spawn: openclaw chat --agent cora 'Dispatch DEVIL for POU2F1 falsification'"
echo "  2. Send CORA the new rules via Telegram (see scripts/cora-new-rules.txt)"
echo "  3. Monitor logs for 24h: journalctl --user -u openclaw -f"
echo "  4. Check Lossless Claw DB after first compaction: ls -la ~/.openclaw/lcm.db"
echo ""
echo "If DEVIL still fails after upgrade, check:"
echo "  journalctl --user -u openclaw --since '5 minutes ago' | grep -i devil"
echo "  openclaw sessions --agent devil"
echo ""
echo "Backup saved at: $BACKUP"
