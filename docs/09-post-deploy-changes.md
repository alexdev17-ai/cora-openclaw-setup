# Post-Deploy Changes (2026-03-08)

Changes made after initial deployment that are not reflected in config files (applied directly on server via `openclaw` CLI).

## Budget Top-Up Cron Job

Added 8th cron job — daily budget top-up at 22:00 UTC:

```bash
openclaw cron add \
  --name "daily-budget-topup" \
  --description "CORA: Daily budget top-up — use remaining headroom on backlog" \
  --cron "0 22 * * *" \
  --tz UTC \
  --session isolated \
  --agent cora \
  --timeout-seconds 3600 \
  --message "Check todays OpenRouter usage via the API: curl -s https://openrouter.ai/api/v1/auth/key with your OPENROUTER_API_KEY. Read the usage_daily field. If spend is under $2.00, identify the highest-value pending work from your backlog in this priority order: (1) run DEVIL falsification on any targets queued but not yet challenged, (2) have ANALYST deep-read any papers scored >= 6 by SCOUT but not yet fully read, (3) run PATENT sweep on any Tier 1 or Tier 2 targets not yet checked for IP landscape, (4) self-education — search for new methodology papers or CRC reviews published this week. Execute tasks until cumulative daily spend reaches $2.00 or you run out of meaningful work. Do not pad work artificially. Log what you did in MEMORY.md under todays date."
```

**Cron job ID on server:** `06615cbe-4624-415b-8918-0e5f6a0d76c3`

## Budget Directives Sent to CORA

- Daily maximum: $5.00 (enforced at OpenRouter API level)
- Daily minimum target: $2.00 (behavioural, enforced via top-up cron)
- CORA instructed to fill headroom in priority order: DEVIL → ANALYST deep reads → PATENT sweeps → self-education

## Operational Directives Sent to CORA

- Autonomous mode: no human input required
- Week 1 (until 2026-03-15): knowledge base build only
- Week 2+: full pipeline, autonomous Notion dossier writing
- Weekly Sunday Telegram digest
- Memory hygiene: keep MEMORY.md under 1500 words

## SCOUT Cron Updated

- Abstract limit removed, set to 285/day (2000/week target)
- Timeout increased from 600s to 1200s
- Cron job ID: `566ee8a8-7f16-4aa4-98f6-b7bfa0d23a89`

## Notion Writer Skill

- Deployed to `/home/cora/.openclaw/workspace-cora/skills/notion-writer/SKILL.md`
- Also committed to `skills/notion-writer/SKILL.md` in this repo
- CORA stores Notion page_id in `target-registry.md` and PATCHes existing dossiers on new evidence
