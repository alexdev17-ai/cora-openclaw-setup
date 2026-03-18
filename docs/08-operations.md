# Ongoing Operations & Maintenance

## Monthly Cost Breakdown

| Component | Agent | Model | Est. Cost/Month |
|-----------|-------|-------|-----------------|
| Server (Hetzner CX32) | -- | -- | ~$10 |
| Daily abstract triage | SCOUT | Gemini Flash | ~$5 |
| Deep reads (~120 papers/week) | ANALYST | Gemini 2.5 Pro | ~$19 |
| Target reasoning + dossiers | CORA | Kimi K2.5 | ~$13 |
| DEVIL falsifications | DEVIL | Kimi K2.5 | ~$10 |
| Weekly combination matrix | CORA | Kimi K2.5 | ~$4 |
| Patent + CT.gov sweeps | PATENT | Gemini Flash | ~$2 |
| Daily briefs + Telegram | CORA | Kimi K2.5 | ~$2 |
| Monthly self-education | ANALYST | Gemini 2.5 Pro | ~$2 |
| **Total** | | | **~$65-75** |

**Note:** Pricing needs verification from a non-corporate network. These estimates are from the original plan and may be outdated.

## Cost Reduction Levers

If costs exceed budget:

1. **Run DEVIL only on targets scoring >= 14** — saves ~$4-6/month
2. **Reduce SCOUT to 3x/week instead of daily** — saves ~$2/month
3. **Batch ANALYST reads to 1x/day instead of 2x** — saves ~$5/month
4. **Use Gemini Flash for DEVIL** instead of Kimi K2.5 — saves ~$5/month (quality tradeoff)

## Memory Maintenance

### Weekly Check
```bash
# Memory file size (keep under 2000 words)
wc -w ~/.openclaw/workspace-cora/MEMORY.md

# If over 2000 words, CORA should move detail to topic files
# Or manually prune stale entries
```

### Monthly Check
```bash
# Processed papers count (monitor growth)
wc -l ~/.openclaw/workspace-cora/processed-papers.md

# Target registry size
wc -l ~/.openclaw/workspace-cora/target-registry.md

# Disk usage
du -sh ~/.openclaw/
```

### Quarterly Cleanup
- Archive old daily logs
- Review deprioritised targets (Tier 4) — remove if no new evidence in 6 months
- Update PubMed query library based on what's producing useful results

## Log Monitoring

```bash
# Tail live gateway logs
journalctl --user -u openclaw -f

# Check for errors in last 24h
journalctl --user -u openclaw --since "24 hours ago" --priority=err

# Check cron job execution history
openclaw cron runs --last 20
```

## OpenClaw Updates

```bash
# Check current version
openclaw --version

# Update to latest
npm update -g openclaw@latest

# Restart service
systemctl --user restart openclaw

# Verify health after update
curl -s http://127.0.0.1:18789/healthz
openclaw doctor
```

**Before major updates:** Back up config and memory files first.

## Adding New PubMed Queries

Edit SCOUT's query library:
1. Add new query to `~/.openclaw/workspace-scout/SOUL.md` under the query library section
2. Or create a topic file: `~/.openclaw/workspace-scout/memory/custom-queries.md`
3. SCOUT will pick up new queries on next rotation

## Updating the Scoring Framework

If CORA's self-education protocol identifies a new scoring methodology:
1. CORA updates her own MEMORY.md with new criteria
2. Review the changes: `cat ~/.openclaw/workspace-cora/MEMORY.md`
3. If the changes are significant, update `SOUL.md` scoring section manually
4. Re-score any Tier 2 (Watching) targets with the updated framework

## Server Scaling

| Signal | Action |
|--------|--------|
| Cron jobs timing out frequently | Increase timeout or upgrade to CX42 |
| Memory files > 1GB total | Add block storage or implement archiving |
| API costs > $100/month consistently | Review cost reduction levers above |
| Need real-time collaboration | Consider CX42 + multiple concurrent users |

## Backup Recovery

If CORA's memory gets corrupted:
```bash
# Restore from git backup
cd ~/.openclaw
git log --oneline -10  # find last good commit
git checkout <commit-hash> -- workspace-cora/MEMORY.md
git checkout <commit-hash> -- workspace-cora/target-registry.md

# Or restore from Hetzner automated backup (full server)
# Use Hetzner Cloud Console > Backups > Restore
```

## Telegram Commands

From Telegram, you can interact with CORA:
- `/query <target>` — get current status and score for a target
- `/dossier <target>` — trigger full dossier write to Notion
- `/pause` — halt the search cycle
- `/resume` — resume the search cycle
- `/status` — current pipeline status

These are interpreted by CORA's SOUL.md, not built-in OpenClaw commands.

## Session Window Management

CORA main session accumulates ~25k tokens per cron cycle. With Lossless Claw installed, compaction is handled automatically via DAG-based summarization. Manual resets should rarely be needed.

### Check session health

```bash
openclaw sessions --agent cora
# Watch the Tokens (ctx %) column
# With Lossless Claw: compaction triggers at 75%, no manual intervention needed
```

### Routine cleanup (run weekly)

Prunes orphaned transcript files and stale cron-run sessions:

```bash
openclaw sessions cleanup --all-agents --enforce --fix-missing
```

### Full main session reset (emergency only)

Only needed if CORA's session is corrupted or Lossless Claw fails. Deletes the transcript on disk and resets all token counters. CORA loses her conversational memory for the main channel but workspace files (MEMORY.md, target-registry.md, etc.) are unaffected.

```bash
bash /home/cora/cora-openclaw-setup/scripts/reset-cora-session.sh
```

### Important: unsupported config keys

OpenClaw does NOT support a top-level sessions config key in openclaw.json. Adding it prevents the gateway from starting. Fix with:

```bash
openclaw doctor --fix
```

### Cron sessions

Cron runs create isolated sessions (agent:cora:cron:<uuid>). These are excluded from Lossless Claw via `ignoreSessionPatterns` to avoid polluting the LCM database.

## Lossless Claw (Context Engine Plugin)

Installed to replace OpenClaw's built-in sliding-window compaction. Every message persists in a SQLite database (`~/.openclaw/lcm.db`). CORA never loses conversational history.

### How it works

1. Messages persist in SQLite, organized by conversation
2. At 75% context usage, older messages are summarized into a DAG
3. Summaries link back to source messages -- nothing is ever deleted
4. CORA gets `lcm_grep`, `lcm_describe`, `lcm_expand` tools for recall

### Key configuration

| Setting | Value | Rationale |
|---------|-------|-----------|
| freshTailCount | 32 | Last 32 messages always in full context |
| contextThreshold | 0.75 | Compaction at 75%, not near-100% |
| incrementalMaxDepth | -1 | Unlimited DAG depth |
| summaryModel | claude-3-5-haiku | Cheap summarization, not main model |
| ignoreSessionPatterns | agent:*:cron:** | Cron sessions excluded from LCM |
| statelessSessionPatterns | agent:*:subagent:** | Subagents read but don't write LCM |

### Monitoring

```bash
# Check LCM database size
ls -lh ~/.openclaw/lcm.db

# Check Lossless Claw plugin status
openclaw plugins list

# View LCM TUI (if installed)
lcm-tui ~/.openclaw/lcm.db
```

### Session idle reset

Session idle window is set to 7 days (`session.reset.idleMinutes: 10080`). This keeps LCM sessions alive long enough for meaningful DAG construction.

### Cost impact

Summarization uses Haiku (~$0.25/M input, $1.25/M output). At ~2-3 compaction cycles per day, estimated additional cost is $0.50-1.00/day. Well within the $5/day budget cap.
