#!/usr/bin/env bash
# reset-cora-session.sh
# Clears the CORA main session context window.
# Safe to run any time -- workspace files are untouched.
# Run when: openclaw sessions shows agent:cora:main at 80%+ ctx usage.

set -e

SESSIONS_FILE="/home/cora/.openclaw/agents/cora/sessions/sessions.json"

python3 - << PYEOF
import json, os, sys

path = ""
with open(path) as f:
    data = json.load(f)

if "agent:cora:main" not in data:
    print("No main session found -- nothing to reset")
    sys.exit(0)

m = data["agent:cora:main"]
tf = m.get("sessionFile")
if tf and os.path.exists(tf):
    os.remove(tf)
    print(f"Deleted transcript: {tf}")
else:
    print("No transcript file found (already clean)")

for k in ["transcriptId", "sessionFile", "abortedLastRun"]:
    m.pop(k, None)
m.update({"tokens": 0, "inputTokens": 0, "outputTokens": 0, "totalTokens": 0, "totalTokensFresh": True})

with open(path, "w") as f:
    json.dump(data, f, indent=2)
print("Main session reset -- token count cleared")
PYEOF

echo "Restarting openclaw service..."
systemctl restart openclaw
sleep 3
systemctl is-active openclaw && echo "openclaw is running" || echo "ERROR: openclaw failed to start"

echo ""
echo "Verify:"
openclaw sessions --agent cora
