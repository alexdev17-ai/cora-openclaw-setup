# Post-Setup Validation

Run every test below. All must pass before CORA is considered operational.

## 1. OpenClaw Service -- VERIFY

```bash
systemctl --user status openclaw
# Expected: active (running)
```

## 2. Gateway Health -- VERIFY

```bash
curl -s http://127.0.0.1:18789/healthz
# Expected: 200 OK (or JSON with status: "ok")
```

## 3. Multi-Agent Configuration -- VERIFY

```bash
openclaw agents list --bindings
# Expected: 6 agents listed:
#   cora (default) -> telegram binding
#   scout-lit
#   scout-data
#   analyst
#   devil
#   patent
```

## 4. Channel Status -- VERIFY

```bash
openclaw channels status --probe
# Expected: telegram channel showing "connected" or "ready"
```

## 5. Telegram Test -- VERIFY

From your Telegram app, message the CORA bot: `/start`
- Expected: CORA responds with a greeting or pairing code
- If pairing: approve from server with `openclaw pairing approve telegram <code>`

## 6. Agent-to-Agent Communication -- VERIFY

```bash
openclaw chat --agent cora
# Then type:
# "Send a test message to SCOUT via sessions_send. Ask SCOUT to confirm receipt."
# Expected: CORA sends message, SCOUT receives and replies
```

## 7. Cron Jobs -- VERIFY

```bash
# List all registered jobs
openclaw cron list
# Expected: 7-8 cron jobs (daily sweep, 2x deep read, weekly crosslink,
#           monthly audit, daily brief, patent sweep, security audit)

# Manually trigger the daily brief
openclaw cron run <daily-brief-job-id>

# Check execution
openclaw cron runs --id <daily-brief-job-id>
# Expected: status "ok", deliveryStatus "delivered"
```

## 8. Security Audit -- VERIFY

```bash
openclaw-guard audit
# Expected: no CRITICAL issues
# WARNINGS are acceptable if understood and documented
```

## 9. Memory Files -- VERIFY

```bash
# Check CORA's memory exists
cat ~/.openclaw/workspace-cora/MEMORY.md
# Expected: initial memory structure

# Check SOUL.md files are deployed
for agent in cora scout-lit scout-data analyst devil patent; do
  echo "=== $agent ==="
  head -5 ~/.openclaw/workspace-$agent/SOUL.md
done
# Expected: each shows the correct persona header
```

## 10. Config Integrity -- VERIFY

```bash
# Check config is valid (gateway won't start with invalid config)
openclaw doctor
# Expected: no errors

# Check file permissions
ls -la ~/.openclaw/openclaw.json
# Expected: -rw------- (600)
```

## 11. Git Backup -- VERIFY

```bash
cd ~/.openclaw
git status
# Expected: clean working tree (or only expected changes)

git log --oneline -5
# Expected: at least the initial commit
```

## 12. CORA Self-Education Kickstart -- VERIFY

After running the kickstart task (see 05-workflows.md):

```bash
# Check MEMORY.md was populated
wc -w ~/.openclaw/workspace-cora/MEMORY.md
# Expected: > 100 words (populated with CRC biology knowledge)

# Check target-registry.md
cat ~/.openclaw/workspace-cora/target-registry.md
# Expected: possibly empty initially, or populated with known targets
```

## 13. First Daily Brief -- VERIFY

Wait for the next 08:00 UTC daily brief cron, or trigger manually:
```bash
openclaw cron run <daily-brief-job-id>
```

Check Telegram for the brief in the expected format:
```
CORA Daily Brief -- [DATE]
Papers reviewed: [N]
New targets flagged: [N]
...
```

## 14. Deployment Verification Script -- VERIFY

```bash
bash scripts/verify-deployment.sh
```
Expected: All checks PASS. No FAIL results. Address any WARN results.

## All Tests Passed?

If all 14 checks pass, CORA is operational. The system will:
- Scan literature daily via SCOUT-LIT
- Query structured databases via SCOUT-DATA
- Read flagged papers via ANALYST
- Score and reason about targets via CORA
- Challenge hypotheses via DEVIL
- Monitor competition via PATENT
- Report to you via Telegram
- Write dossiers to Notion when targets hit threshold
