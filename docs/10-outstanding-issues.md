# CORA Outstanding Issues — Updated 2026-03-18

## Status Key
- SOLVED: Fix created and ready to deploy
- OPEN: Still needs work
- ACCEPTED: Known limitation, workaround in place

---

## Issue 1: DEVIL Can't Spawn Subagents — SOLVED

**Symptom:** `sessions_spawn` returns "agentId is not allowed (allowed: none)". DEVIL falsification queue backed up (POU2F1, VTCN1, USP1). Gateway also reports "agents.devil failed".

**Root Cause:** Two issues:
1. Missing `subagents.allowAgents` config on CORA agent — `sessions_spawn` requires explicit per-agent permission separate from `agentToAgent` (which only covers `sessions_send`). Source: `src/agents/subagent-spawn.ts`.
2. OpenClaw v2026.3.7 bug in cross-agent workspace resolution, fixed in v2026.3.13 (PR #40176).

**Fix:** `scripts/apply-server-fixes.sh` does both:
- Adds `"subagents": {"allowAgents": ["scout-lit","scout-data","analyst","devil","patent"]}` to CORA's agent config
- Upgrades OpenClaw to latest (fixes workspace resolution)

**Fallback:** If DEVIL still fails after upgrade, run `scripts/diagnose-devil.sh` to check model availability, workspace, and gateway connectivity.

---

## Issue 2: Cron Data Lag (3 Days Behind) — SOLVED

**Symptom:** Daily briefs show stale data. Concurrent cron jobs overwrite each other's MEMORY.md changes.

**Root Cause:** `maxConcurrentRuns: 6` causes race condition. Parallel cron jobs get stale snapshots, last-write-wins.

**Fix — two parts:**

### Part A: SERVER (in apply-server-fixes.sh)
Config patched: `maxConcurrentRuns: 6 -> 2`

Additionally, OpenClaw v2026.3.13 includes "prevent isolated cron nested lane deadlocks" (PR #45459).

### Part B: PROMPT (in cora-new-rules.txt)
CORA instructed to serialize writes: subagents push via `sessions_send`, CORA serializes all writes to shared files.

---

## Issue 3: Context Window Overflow — SOLVED

**Symptom:** CORA's main session fills ~25K tokens/cron cycle. At 262K window, fills in ~3 weeks. Causes aborted flag and degraded responses.

**Root Cause:** OpenClaw's built-in sliding-window compaction deletes old messages permanently. CORA loses conversational context.

**Fix:** Lossless Claw plugin installed via `apply-server-fixes.sh`. DAG-based compaction at 75% threshold. Every message persists in SQLite. CORA gets `lcm_grep`/`lcm_expand` for recall.

Session idle window extended to 7 days for LCM compatibility.

---

## Issue 4: Target Memory Loss (MFAP2, OSBPL3) — SOLVED

**Symptom:** Targets silently dropped from pipeline when MEMORY.md budget overflowed.

**Root Cause:** No canonical persistent record enforced. Memory churn drops targets without documentation.

**Fix — two parts:**

### Part A: Lossless Claw (systemic)
Even if MEMORY.md overflows, CORA can `lcm_grep "MFAP2"` to recall any historical context.

### Part B: PROMPT (in cora-new-rules.txt)
New rule: `target-registry.md` is append-only canonical record. Every target gets a disposition (ACTIVE/WATCHING/ARCHIVED/REJECTED). Never remove rows. MFAP2 and OSBPL3 must be re-evaluated immediately.

---

## Issue 5: Notion API Write — OPEN (requires manual credentials)

**Symptom:** CORA can read Notion but not write. Config has REPLACE_ME placeholders.

**Root Cause:** Credentials never populated.

**Fix — SERVER only (manual):**
1. Go to `notion.so/my-integrations` -> get the `secret_xxx...` token
2. Get the database ID from the Notion dossier database URL
3. Edit `~/.openclaw/openclaw.json` on server:
   - Replace `REPLACE_ME_WITH_NOTION_API_KEY` with `secret_xxx...`
   - Replace `REPLACE_ME_WITH_NOTION_DATABASE_ID` with actual ID
4. Restart: `systemctl --user restart openclaw`
5. Tell CORA: "Notion credentials are live. Test by writing a page."

---

## Issue 6: Perplexity/web_search — OPEN (low priority)

**Symptom:** `web_search` tool fails. `web_fetch` works. Gateway has no provider config for Perplexity.

**Root Cause:** Missing `providers` block in Gateway config.

**Fix — SERVER:**
```bash
# Check OpenClaw docs for current Gateway provider schema:
openclaw doctor --verbose
openclaw gateway --help
```

Add Perplexity provider config. Exact schema depends on OpenClaw version.

**Priority: LOW** — Europe PMC + web_fetch covers 90%+ of CORA's search needs.

---

## Issue 7: DepMap API Reference Error — SOLVED

**Symptom:** Connectivity test URL in API reference doc is wrong.

**Fix:** PROMPT to CORA (in cora-new-rules.txt): remove DepMap connectivity test URL, note DepMap is download-only CSV.

---

## Issue 8: Subagent Polling (50% "not found") — ACCEPTED

**Symptom:** `process poll` fails for subagent sessions.

**Root Cause:** Architectural constraint — session isolation prevents cross-session polling.

**Status:** CORA already using push-based pattern (`sessions_send`). New rules reinforce this.

---

## Issue 9: OpenClaw Version Outdated — SOLVED

**Symptom:** Running v2026.3.7, 6 versions behind latest (v2026.3.13-1).

**Fix:** `apply-server-fixes.sh` runs `npm update -g openclaw@latest`.

Key fixes in v2026.3.7 -> v2026.3.13:
- Cross-agent subagent spawn workspace resolution (DEVIL fix)
- Cron isolated lane deadlock prevention
- Compaction token count sanity check
- Persona/language continuity in compaction summaries
- Session reset preserves account/thread IDs
- Config validation for agents.list[] params field

---

## Summary: Fix Priority and Deployment

| # | Issue | Status | Deployed By |
|---|-------|--------|-------------|
| 1 | DEVIL spawn | SOLVED | apply-server-fixes.sh |
| 2 | Cron data lag | SOLVED | apply-server-fixes.sh + cora-new-rules.txt |
| 3 | Context overflow | SOLVED | apply-server-fixes.sh (Lossless Claw) |
| 4 | Target memory loss | SOLVED | Lossless Claw + cora-new-rules.txt |
| 5 | Notion write | OPEN | Manual credential entry |
| 6 | Perplexity | OPEN | Manual Gateway config |
| 7 | DepMap reference | SOLVED | cora-new-rules.txt |
| 8 | Subagent polling | ACCEPTED | N/A |
| 9 | OpenClaw version | SOLVED | apply-server-fixes.sh |

### Deployment Sequence

1. SSH into Hetzner server
2. `cd ~/cora-openclaw-setup && git pull`
3. `chmod +x scripts/apply-server-fixes.sh scripts/diagnose-devil.sh`
4. `bash scripts/apply-server-fixes.sh`
5. If DEVIL still fails: `bash scripts/diagnose-devil.sh`
6. Send CORA the Telegram message from `scripts/cora-new-rules.txt`
7. (Optional) Populate Notion credentials manually
8. Monitor 24h: `journalctl --user -u openclaw -f`
