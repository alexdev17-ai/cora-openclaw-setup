# Workflows & Scheduler

## Cron Job Registration

OpenClaw cron jobs are registered via CLI (NOT config file). Each job runs in an isolated session.

**IMPORTANT:** Timeout must be >= 300 seconds. Isolated sessions need cold-start time.

## 4-Tier Scheduler

### Tier 1: Daily Abstract Sweep (SCOUT-LIT) -- AUTO

```bash
openclaw cron add \
  --name "daily-abstract-sweep" \
  --description "SCOUT-LIT: Daily literature triage across all sources" \
  --cron "0 3 * * *" \
  --tz "UTC" \
  --session "isolated" \
  --agentId "scout-lit" \
  --message "Run today's abstract sweep. Query all PubMed groups in rotation. For each abstract, score 1-10 for CRC target discovery relevance. Queue >= 6 for ANALYST deep read. Flag >= 8 as PRIORITY. Update processed-papers.md. Send summary to CORA via sessions_send." \
  --timeout-seconds 600 \
  --announce \
  --channel telegram \
  --to "REPLACE_ME_TELEGRAM_CHAT_ID"
```

### Tier 1b: Weekly Structured Data Refresh (SCOUT-DATA) -- AUTO

```bash
openclaw cron add \
  --name "weekly-data-refresh" \
  --description "SCOUT-DATA: Weekly structured DB refresh on Tier 1/2 targets" \
  --cron "0 4 * * 3" \
  --tz "UTC" \
  --session "isolated" \
  --agentId "scout-data" \
  --message "Run structured database refresh on all Tier 1 and Tier 2 targets in target-registry.md. For each target: query ChEMBL for new compounds, ClinVar for new variants, OpenAlex for citation momentum, cBioPortal for updated frequencies. Send updated profiles to CORA via sessions_send." \
  --timeout-seconds 900
```

### Tier 2: Deep Read Queue (ANALYST) -- AUTO

```bash
# Morning batch
openclaw cron add \
  --name "deep-read-morning" \
  --description "ANALYST: Process deep-read queue (morning batch)" \
  --cron "0 6 * * *" \
  --tz "UTC" \
  --session "isolated" \
  --agentId "analyst" \
  --message "Process all papers in the deep-read queue added in the last 12 hours. Batch up to 20 papers per read. Extract structured data per paper using the JSON schema. Flag any new target not in target-registry.md. Send extracted data to CORA via sessions_send." \
  --timeout-seconds 900

# Evening batch
openclaw cron add \
  --name "deep-read-evening" \
  --description "ANALYST: Process deep-read queue (evening batch)" \
  --cron "0 18 * * *" \
  --tz "UTC" \
  --session "isolated" \
  --agentId "analyst" \
  --message "Same as morning deep read. Process afternoon queue additions." \
  --timeout-seconds 900
```

### Tier 3: Weekly Cross-Linking (CORA) -- AUTO

```bash
openclaw cron add \
  --name "weekly-crosslink" \
  --description "CORA: Weekly hypothesis synthesis and cross-linking" \
  --cron "0 8 * * 3" \
  --tz "UTC" \
  --session "isolated" \
  --agentId "cora" \
  --message "Cross-linking synthesis session. Review all new entries in target-registry.md this week. For each target with >= 2 new papers: search memory for prior mentions, look for mechanistic connections, assess whether new evidence strengthens or weakens the case. Run the Combination Hypothesis Matrix (4 types) across all Tier 1 and Tier 2 targets. Write synthesis note. Send Telegram summary of interesting cross-links." \
  --timeout-seconds 1200 \
  --announce \
  --channel telegram \
  --to "REPLACE_ME_TELEGRAM_CHAT_ID"
```

### Tier 4: Monthly Readiness Audit (CORA) -- AUTO

```bash
openclaw cron add \
  --name "monthly-target-audit" \
  --description "CORA: Monthly target readiness audit + self-education" \
  --cron "0 9 1 * *" \
  --tz "UTC" \
  --session "isolated" \
  --agentId "cora" \
  --message "Full readiness audit. Re-score every target with score >= 12 using latest evidence. Identify targets that crossed dossier threshold. Flag targets that weakened. Run self-education check: search for new target assessment frameworks published this month. Update scoring methodology if warranted. Send updated scorecard via Telegram." \
  --timeout-seconds 1800 \
  --announce \
  --channel telegram \
  --to "REPLACE_ME_TELEGRAM_CHAT_ID"
```

### Daily Brief (CORA) -- AUTO

```bash
openclaw cron add \
  --name "daily-brief" \
  --description "CORA: Daily Telegram check-in" \
  --cron "0 8 * * *" \
  --tz "UTC" \
  --session "isolated" \
  --agentId "cora" \
  --message "Send daily Telegram check-in. Format: papers reviewed, new targets flagged, dossiers ready, interesting but inconclusive signals, in-progress status." \
  --timeout-seconds 300 \
  --announce \
  --channel telegram \
  --to "REPLACE_ME_TELEGRAM_CHAT_ID"
```

### Patent & Trial Sweep (PATENT) -- AUTO

```bash
openclaw cron add \
  --name "weekly-patent-sweep" \
  --description "PATENT: Weekly patent and clinical trial scan" \
  --cron "0 10 * * 1" \
  --tz "UTC" \
  --session "isolated" \
  --agentId "patent" \
  --message "Run weekly patent and clinical trial sweep. Use exec+curl to query ClinicalTrials.gov API v2 for new CRC Phase I/II programs. Use web_search to search Google Patents for new CRC patent filings. Check for overlap with CORA's target registry. Send structured report to CORA via sessions_send." \
  --timeout-seconds 600
```

### Nightly Security Audit -- AUTO

```bash
openclaw cron add \
  --name "nightly-security-audit" \
  --description "Security: Nightly automated audit" \
  --cron "0 3 * * *" \
  --tz "UTC" \
  --session "isolated" \
  --message "Execute security audit. Check: process/network audit, sensitive directory changes, system cron, OpenClaw cron list, SSH security, config baseline, disk usage, environment variables. Report all 13 metrics explicitly (even healthy ones)." \
  --timeout-seconds 300 \
  --announce \
  --channel telegram \
  --to "REPLACE_ME_TELEGRAM_CHAT_ID" \
  --thinking off
```

## Post-Registration Verification -- VERIFY

```bash
# List all registered cron jobs
openclaw cron list

# Manually trigger one to test
openclaw cron run <jobId>

# Check execution status
openclaw cron runs --id <jobId>
# Confirm: status != "error", deliveryStatus == "delivered"
```

## CORA's Self-Education Kickstart Task

Run this once after setup to populate CORA's initial knowledge:

```bash
openclaw chat --agent cora
```

Then send:
```
Initialise your knowledge base. Search PubMed and Semantic Scholar for:
(1) published frameworks for scoring early oncology drug targets (TARGET framework, OICR criteria, 2020-2026 reviews on druggability and tractability),
(2) key reviews on CRC molecular subtypes (MSI/MSS, CMS classification, KRAS/BRAF/PIK3CA landscape),
(3) the most cited 2023-2026 CRC preclinical target papers.

Read the most relevant papers using your deep reading capability.
Populate your MEMORY.md with: target scoring criteria learned, CRC biology landscape, initial search query library.
When done, send me a Telegram summary of what you have learned.
```

## Combination Hypothesis Matrix (Weekly Protocol)

During the weekly cross-linking session, CORA runs this matrix across all Tier 1/2 targets:

| Type | Question | Output |
|------|----------|--------|
| Parallel Pathway Block | Does another target compensate if this one is inhibited? | Co-targeting hypothesis |
| Resistance Anticipation | Is Target B a known resistance mechanism to Target A? | Anticipatory combination pair |
| Cold-to-Hot Enabler | Does modulating Target A change immune microenvironment? | Checkpoint combination hypothesis |
| Modality Expansion | Can this target be addressed by ADC/bispecific/degrader? | Novel modality hypothesis |
