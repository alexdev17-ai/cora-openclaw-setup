# Ongoing Operations & Maintenance

## Monthly Cost Breakdown

| Component | Agent | Model | Est. Cost/Month |
|-----------|-------|-------|-----------------|
| Server (Hetzner CX32) | -- | -- | ~$10 |
| Daily abstract triage | SCOUT | Gemini Flash | ~$5 |
| Deep reads (~120 papers/week) | ANALYST | MiniMax-01 | ~$19 |
| Target reasoning + dossiers | CORA | Kimi K2.5 | ~$13 |
| DEVIL falsifications | DEVIL | Kimi K2.5 | ~$10 |
| Weekly combination matrix | CORA | Kimi K2.5 | ~$4 |
| Patent + CT.gov sweeps | PATENT | Gemini Flash | ~$2 |
| Daily briefs + Telegram | CORA | Kimi K2.5 | ~$2 |
| Monthly self-education | ANALYST | MiniMax-01 | ~$2 |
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

CORAs main session accumulates ~25k tokens per cron cycle. At this rate the 262k context window fills in ~3 weeks, causing an flag and degraded responses.


## Session Window Management

CORA main session accumulates ~25k tokens per cron cycle. At this rate the 262k context window fills in ~3 weeks, causing an aborted flag and degraded responses.

### Check session health

```bash
openclaw sessions --agent cora
# Watch the Tokens (ctx %) column -- act at 80%+
```

### Routine cleanup (run weekly)

Prunes orphaned transcript files and stale cron-run sessions:

```bash
openclaw sessions cleanup --all-agents --enforce --fix-missing
```

### Full main session reset (when ctx% hits 80%+)

Deletes the transcript on disk and resets all token counters. CORA loses her conversational memory for the main channel but workspace files (MEMORY.md, target-registry.md, etc.) are unaffected.

```bash
bash /home/cora/cora-openclaw-setup/scripts/reset-cora-session.sh
```

### Important: unsupported config keys

OpenClaw does NOT support a top-level sessions config key in openclaw.json. Adding it prevents the gateway from starting. Fix with:

```bash
openclaw doctor --fix
```

### Cron sessions

Cron runs create isolated sessions (agent:cora:cron:<uuid>). These do not share context with the main session and are cleaned up by the weekly cleanup command above.
