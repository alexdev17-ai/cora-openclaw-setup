#!/usr/bin/env bash
# diagnose-devil.sh — Run if DEVIL still fails after OpenClaw upgrade
# Checks all possible causes of DEVIL spawn/gateway failures

set -euo pipefail

echo "=== DEVIL Diagnostic ==="
echo "Date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo ""

CONFIG="$HOME/.openclaw/openclaw.json"

# 1. Check OpenClaw version
echo "[1] OpenClaw version:"
openclaw --version 2>/dev/null || echo "  ERROR: openclaw not in PATH"
echo ""

# 2. Check DEVIL agent config
echo "[2] DEVIL agent config:"
python3 -c "
import json
with open('$CONFIG') as f:
    cfg = json.load(f)
agents = {a['id']: a for a in cfg.get('agents', {}).get('list', [])}
if 'devil' in agents:
    d = agents['devil']
    print(f'  ID: {d[\"id\"]}')
    print(f'  Model: {d.get(\"model\", {}).get(\"primary\", \"NOT SET\")}')
    print(f'  Workspace: {d.get(\"workspace\", \"NOT SET\")}')
    print(f'  Tools allow: {d.get(\"tools\", {}).get(\"allow\", \"DEFAULT (all)\")}')
    print(f'  Tools deny: {d.get(\"tools\", {}).get(\"deny\", \"NONE\")}')
else:
    print('  ERROR: devil agent not found in config!')
"
echo ""

# 3. Check agentToAgent config
echo "[3] Agent-to-agent config:"
python3 -c "
import json
with open('$CONFIG') as f:
    cfg = json.load(f)
a2a = cfg.get('tools', {}).get('agentToAgent', {})
print(f'  Enabled: {a2a.get(\"enabled\", False)}')
print(f'  Allow list: {a2a.get(\"allow\", \"NOT SET\")}')
if 'devil' not in a2a.get('allow', []):
    print('  WARNING: devil not in agentToAgent.allow list!')
"
echo ""

# 4. Check DEVIL workspace exists
echo "[4] DEVIL workspace:"
DEVIL_WS="$HOME/.openclaw/workspace-devil"
if [ -d "$DEVIL_WS" ]; then
    echo "  Exists: $DEVIL_WS"
    echo "  Contents:"
    ls -la "$DEVIL_WS/" 2>/dev/null | head -10
    echo ""
    if [ -f "$DEVIL_WS/SOUL.md" ]; then
        echo "  SOUL.md: $(wc -l < "$DEVIL_WS/SOUL.md") lines"
    else
        echo "  WARNING: No SOUL.md in DEVIL workspace!"
    fi
else
    echo "  ERROR: Workspace does not exist at $DEVIL_WS"
    echo "  Creating workspace..."
    mkdir -p "$DEVIL_WS"
fi
echo ""

# 5. Check DEVIL sessions
echo "[5] DEVIL sessions:"
openclaw sessions --agent devil 2>/dev/null || echo "  No active sessions"
echo ""

# 6. Check gateway/model connectivity
echo "[6] Gateway health:"
curl -sf http://127.0.0.1:18789/healthz 2>/dev/null && echo "  OK" || echo "  Gateway not responding"
echo ""

# 7. Check OpenRouter model availability (DEVIL uses kimi-k2.5)
echo "[7] Model connectivity (Kimi K2.5 via OpenRouter):"
OPENROUTER_KEY=$(python3 -c "
import json
with open('$CONFIG') as f:
    cfg = json.load(f)
print(cfg.get('env', {}).get('OPENROUTER_API_KEY', ''))
" 2>/dev/null)

if [ -z "$OPENROUTER_KEY" ] || [ "$OPENROUTER_KEY" = "REPLACE_ME_WITH_OPENROUTER_API_KEY" ]; then
    echo "  WARNING: OpenRouter API key not configured!"
else
    echo "  API key present (${OPENROUTER_KEY:0:8}...)"
    # Quick model check
    curl -sf -H "Authorization: Bearer $OPENROUTER_KEY" \
        "https://openrouter.ai/api/v1/models" 2>/dev/null | \
        python3 -c "
import json, sys
try:
    data = json.load(sys.stdin)
    models = [m['id'] for m in data.get('data', []) if 'kimi' in m['id'].lower()]
    if models:
        print(f'  Kimi models available: {models}')
    else:
        print('  WARNING: No Kimi models found on OpenRouter!')
except:
    print('  Could not parse OpenRouter response')
" 2>/dev/null || echo "  Could not reach OpenRouter API"
fi
echo ""

# 8. Check recent DEVIL-related errors in logs
echo "[8] Recent DEVIL errors (last 24h):"
journalctl --user -u openclaw --since "24 hours ago" 2>/dev/null | \
    grep -i "devil\|sessions_spawn\|agentId" | tail -20 || \
    echo "  No DEVIL-related log entries found"
echo ""

# 9. Attempt a test spawn
echo "[9] Test spawn (dry run):"
echo "  To test DEVIL spawn manually, run:"
echo "    openclaw chat --agent cora --once 'Dispatch DEVIL for a test falsification of AURKA. Report the dispatch result only.'"
echo ""

echo "=== Diagnostic Complete ==="
echo ""
echo "Common fixes if DEVIL still fails after upgrade:"
echo "  1. Model issue: Change DEVIL model to a known-working one:"
echo "     python3 -c \"..."
echo "     # Edit ~/.openclaw/openclaw.json, change devil model to:"
echo "     # 'openrouter/google/gemini-2.5-flash' (cheaper, reliable)"
echo "     # or 'openrouter/anthropic/claude-sonnet-4-20250514' (stronger)"
echo ""
echo "  2. Workspace missing SOUL.md: Copy from repo:"
echo "     cp ~/cora-openclaw-setup/agents/devil-soul.md ~/.openclaw/workspace-devil/SOUL.md"
echo ""
echo "  3. Gateway provider issue: Check OpenRouter dashboard for rate limits"
