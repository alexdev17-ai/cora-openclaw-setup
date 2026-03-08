# Product Requirements Document (PRD)

## Project Overview

**Name**: CORA OpenClaw Handover Package
**Goal**: Consolidate research findings and planning corpus into a GitHub-hosted directory of authoritative, copy-pasteable files that another Claude instance can execute to deploy a CRC drug target discovery multi-agent system on OpenClaw.
**Stack**: Markdown, JSON5 (OpenClaw config), Bash (setup commands)

## Key Context

- **Project dir**: `/Users/kjqv564/Documents/claude-projects/cora-openclaw-setup`
- **Research findings**: `research/00-verified-facts.md` (most important — verified from GitHub), `research/01-openclaw-platform.md`, `research/03-security.md`, `research/04-drug-discovery-ai.md`, `research/05-best-practices.md`
- **Original planning corpus**: User pasted 3 documents (base manual, multi-agent scaling, Module 2 scientific framework). Module 2 SUPERSEDES base manual where they conflict.
- **CRITICAL CONFIG CORRECTION**: OpenClaw uses JSON5 (`~/.openclaw/openclaw.json`), NOT YAML
- **CRITICAL INSTALL CORRECTION**: `npm install -g openclaw@latest`, NOT curl script
- **CRITICAL SKILL CORRECTION**: `npx openclawskill install`, NOT `openclaw skills install`
- **Git repo**: https://github.com/kjqv564_azu/cora-openclaw-setup (private)
- **User context**: First-time OpenClaw setup, has Hetzner account already, AZ corporate network blocks AI sites

## Important Files to Read

Before each task, read `research/00-verified-facts.md` for the authoritative verified data. For scientific content, the user's original planning corpus (embedded in the task descriptions) is the source of truth.

---

## Tasks

### Task 1
```yaml
id: 1
category: documentation
priority: 1
description: "Create docs/01-architecture.md — System architecture overview with corrected text diagrams showing the 5-agent team (CORA, SCOUT, ANALYST, DEVIL, PATENT), model routing (Kimi K2.5 for reasoning, MiniMax-01 for reading, Gemini Flash for extraction), and data flow (PubMed -> SCOUT -> ANALYST -> CORA -> DEVIL -> Notion/Telegram). Include dependency graph showing which setup steps must happen before others. Tag each component as verified/unverified based on research/00-verified-facts.md. Mention that config is JSON5 not YAML, install is npm not curl."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/01-architecture.md && echo 'exists'"
    expect: "exists"
  - run: "grep -c 'JSON5' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/01-architecture.md"
    expect: "1"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 2
```yaml
id: 2
category: documentation
priority: 1
description: "Create docs/02-infrastructure.md — Hetzner setup guide. Keep SHORT (user already has account). Include: recommended instance (CX32, 4 vCPU, 8GB RAM), Ubuntu 24.04, server hardening (create cora user, UFW, fail2ban), Node.js 22 via nvm. Tag steps as HUMAN (provision server, SSH key) or AUTO (apt install, nvm install, npm install openclaw). Skip pricing details. Include the openclaw onboard command and systemd verification."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/02-infrastructure.md && echo 'exists'"
    expect: "exists"
  - run: "grep -c 'HUMAN' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/02-infrastructure.md"
    expect: "exists"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 3
```yaml
id: 3
category: infrastructure
priority: 1
description: "Create config/openclaw.json — The COMPLETE OpenClaw config file in JSON5. Must include ALL 5 agents (cora with kimi-k2.5, scout with gemini-2.5-flash, analyst with minimax-01, devil with kimi-k2.5, patent with gemini-2.5-flash). Include bindings routing telegram to cora. Include tools.agentToAgent enabled with all 5 agents. Include env section with OPENROUTER_API_KEY placeholder. Include identity for CORA. Include session config. Include cron config section. Include logging config. Use the VERIFIED config schema from research/00-verified-facts.md — this is JSON5 with agents.list[], bindings[], channels.telegram, etc. DO NOT use YAML syntax."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/config/openclaw.json && echo 'exists'"
    expect: "exists"
  - run: "grep -c 'agentToAgent' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/config/openclaw.json"
    expect: "1"
  - run: "grep -c 'kimi-k2.5' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/config/openclaw.json"
    expect: "exists"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 4
```yaml
id: 4
category: documentation
priority: 1
description: "Create agents/cora-soul.md — CORA's complete SOUL.md persona file. This is the MOST IMPORTANT file. Merge the Module 2 scientific framework (SOUL.md replacement from Section 1) with the personality traits from the base manual. Include ALL of: Section 1 Fundamental Principles, Section 2 CRC Molecular Landscape (founding mutations table, CMS subtypes, precision strike classes A-E), Section 3 the 7-step reasoning protocol, Section 4 CRC priority research areas (5 priorities), Section 5 combination drug target discovery protocol, Section 6 target quality tiers, Section 7 hard scope limits, Section 8 self-education protocol. Also include the personality traits: skeptic-first, transparent about uncertainty, structured and traceable, not a clinician, curious about mechanism. The 9-dimension /45 scoring rubric should be included. Dossier readiness threshold >= 28/45 (or >= 23/45 for Priority 1-2 areas). Include daily Telegram check-in format. Include Notion dossier format. This file should be 800-1200 lines — do NOT truncate the scientific content."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/agents/cora-soul.md && echo 'exists'"
    expect: "exists"
  - run: "wc -l < /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/agents/cora-soul.md | awk '{print ($1 > 400) ? \"long_enough\" : \"too_short\"}'"
    expect: "long_enough"
  - run: "grep -c 'KRAS' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/agents/cora-soul.md"
    expect: "exists"
  - run: "grep -c 'STEP 7' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/agents/cora-soul.md"
    expect: "exists"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 5
```yaml
id: 5
category: documentation
priority: 2
description: "Create agents/devil-soul.md — DEVIL's complete SOUL.md. Merge the DEVIL persona from the base manual with the CRC-specific falsification protocol from Module 2 (5 challenges: cell line artefact test, downstream redundancy test, normal tissue expression test, immune status conflation test, MSS/MSI conflation test). Include the verdict format (red/yellow/green). Include the standard falsification protocol (counter-evidence search, confounding analysis, redundancy check). Add improvement from research/04-drug-discovery-ai.md: hard rules that PREVENT bad behavior, not just describe good behavior. DEVIL must be concise but thorough — remove the 400 word limit, replace with 'structured, no fluff, always cite papers'. Include instructions for searching PubMed for counter-evidence."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/agents/devil-soul.md && echo 'exists'"
    expect: "exists"
  - run: "grep -c 'HCT116' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/agents/devil-soul.md"
    expect: "exists"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 6
```yaml
id: 6
category: documentation
priority: 2
description: "Create agents/scout-soul.md — SCOUT literature surveillance specialist persona. SCOUT uses Gemini Flash for high-volume abstract triage. Define: role (scan PubMed, Europe PMC, Semantic Scholar, Lens.org daily), scoring (1-10 relevance, queue >= 6 for deep read, >= 8 for priority alert), output format (structured JSON per abstract), communication (report back to CORA via sessions_send with list of flagged papers). Include the full PubMed query library from Module 2 (all 8 groups). SCOUT does NOT make target assessments — only triage and flag."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/agents/scout-soul.md && echo 'exists'"
    expect: "exists"
  - run: "grep -c 'PubMed' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/agents/scout-soul.md"
    expect: "exists"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 7
```yaml
id: 7
category: documentation
priority: 2
description: "Create agents/analyst-soul.md — ANALYST data extraction specialist persona. Uses MiniMax-01 for batched paper reading (leverage 4M context). Define: role (read full papers from deep-read queue, extract structured data), output format (JSON schema with all fields: target_name, aliases, crc_subtype, model_systems, experimental_approach, phenotypes, mechanism_summary, druggability_hints, novelty_note, key_finding, evidence_strength, doi, journal, year, first_author, institution). Include instructions for batching (up to 20 papers per call). ANALYST does NOT score or evaluate — only extract."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/agents/analyst-soul.md && echo 'exists'"
    expect: "exists"
  - run: "grep -c 'target_name' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/agents/analyst-soul.md"
    expect: "exists"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 8
```yaml
id: 8
category: documentation
priority: 2
description: "Create agents/patent-soul.md — PATENT competitive intelligence specialist persona. Uses Gemini Flash. Define: role (scan Lens.org for CRC-relevant patents, clinicaltrials.gov for active programs, monitor industry news). Output format: structured patent summaries and competitive landscape updates. Report back to CORA via sessions_send. Include patent query templates for CRC drug targets."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/agents/patent-soul.md && echo 'exists'"
    expect: "exists"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 9
```yaml
id: 9
category: documentation
priority: 1
description: "Create science/crc-framework.md — The complete CRC scientific epistemology. Include ALL of: founding mutations table (APC, KRAS, TP53, PIK3CA, SMAD4, BRAF V600E, HER2, MSI-H/dMMR, MSS/pMMR with frequencies and drug dev implications), CMS subtypes table (CMS1-4 with frequency, biology, immune state, therapeutic opportunity), precision strike classes (A-E definitions with examples), 5 priority research areas (MSS cold-to-hot, SL in KRAS/APC/SMAD4, BRAF resistance, ADCs/novel modalities, undruggable space). This is reference material for the executing Claude — include full detail."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/science/crc-framework.md && echo 'exists'"
    expect: "exists"
  - run: "grep -c 'CMS4' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/science/crc-framework.md"
    expect: "exists"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 10
```yaml
id: 10
category: documentation
priority: 1
description: "Create science/scoring-rubric.md — The 9-dimension /45 scoring system. Include: full rubric table (9 dimensions with 0 and 5 anchors), dossier readiness threshold (>= 28/45, or >= 23/45 for Priority 1-2), qualitative gates (2 independent groups, >= 1 in vivo, no active Phase I+, yellow/green evidence), the combination hypothesis matrix (4 types), and the target quality tiers (Tier 1-4). Include the Notion dossier template structure."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/science/scoring-rubric.md && echo 'exists'"
    expect: "exists"
  - run: "grep -c 'Dimension' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/science/scoring-rubric.md"
    expect: "exists"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 11
```yaml
id: 11
category: documentation
priority: 1
description: "Create science/query-library.md — All PubMed and data source queries from the plan. Include all 8 groups: (1) molecular subtypes/driver oncogenes, (2) resistance mechanisms, (3) transcription factors/undruggables, (4) TME targets, (5) metabolic targets, (6) CRISPR/functional genomics, (7) preprints (Europe PMC), (8) patents (Lens.org). Also include the Module 2 queries: SL queries, MSS cold-to-hot queries, ADC/novel modality queries, resistance mechanism queries, functional genomics queries. Include DepMap, OpenTargets, and ChEMBL API query examples."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/science/query-library.md && echo 'exists'"
    expect: "exists"
  - run: "grep -c 'PubMed' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/science/query-library.md"
    expect: "exists"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 12
```yaml
id: 12
category: documentation
priority: 1
description: "Create docs/03-openclaw-install.md — OpenClaw installation and configuration guide. Include CORRECTED install method (npm install -g openclaw@latest, NOT curl). Include openclaw onboard --install-daemon. Include how to set up the 5-agent config (reference config/openclaw.json). Include skill installation (npx openclawskill install, NOT openclaw skills install). Include security scanning (reference openclaw-security-guard from npm). Include Docker alternative (reference official docker-compose.yml). Tag steps as HUMAN/AUTO/VERIFY."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/03-openclaw-install.md && echo 'exists'"
    expect: "exists"
  - run: "grep -c 'npm install' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/03-openclaw-install.md"
    expect: "exists"
dependencies: [2]
passes: false
status: todo
notes: ""
```

### Task 13
```yaml
id: 13
category: documentation
priority: 2
description: "Create docs/04-integrations.md — Telegram, Notion, and API setup. Include Telegram bot creation (BotFather), bot token config (JSON5 format in openclaw.json), pairing process, allowlist config. Include Notion setup via skill installation. Include OpenRouter API key setup (env.OPENROUTER_API_KEY in openclaw.json). Include PubMed E-utilities API setup. Tag steps as HUMAN/AUTO/VERIFY."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/04-integrations.md && echo 'exists'"
    expect: "exists"
dependencies: [3]
passes: false
status: todo
notes: ""
```

### Task 14
```yaml
id: 14
category: documentation
priority: 2
description: "Create docs/05-workflows.md — Scheduler, pipelines, and operational workflows. Include the 4-tier scheduler with CORRECTED cron syntax (openclaw cron add CLI commands, NOT YAML config). Daily abstract sweep (SCOUT, 03:00 UTC), twice-daily deep reads (ANALYST, 06:00 and 18:00 UTC), weekly cross-linking (CORA, Wednesday 08:00), monthly audit (CORA, 1st of month). Include the combination hypothesis matrix weekly protocol. Include self-education monthly protocol. Include example cron commands."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/05-workflows.md && echo 'exists'"
    expect: "exists"
  - run: "grep -c 'openclaw cron add' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/05-workflows.md"
    expect: "exists"
dependencies: [3]
passes: false
status: todo
notes: ""
```

### Task 15
```yaml
id: 15
category: documentation
priority: 1
description: "Create docs/06-security.md — Security hardening guide based on research/03-security.md and the slowmist security practice guide. Include: Docker deployment option (reference official docker-compose.yml), UFW firewall rules (allow SSH + outbound to API endpoints only), API key management (env vars in openclaw.json, not plaintext), openclaw-security-guard installation (npm install -g openclaw-security-guard && openclaw-guard audit), nightly security audit cron (from slowmist guide with 13 metrics), ClawHub supply chain risks (recommend workspace skills over ClawHub for critical components, use SkillFortify for anything from ClawHub), memory backup via git, OpenRouter budget caps. Tag steps as HUMAN/AUTO/VERIFY."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/06-security.md && echo 'exists'"
    expect: "exists"
  - run: "grep -c 'security-guard' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/06-security.md"
    expect: "exists"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 16
```yaml
id: 16
category: documentation
priority: 2
description: "Create docs/07-validation.md — Post-setup testing checklist. Include specific test commands for each component: systemctl --user status openclaw, openclaw agents list --bindings, openclaw channels status --probe, test Telegram message, test sessions_send between agents, test cron job manual trigger (openclaw cron run <jobId>), verify CORA self-education kickstart task, verify memory file creation, openclaw-guard audit. Each test should have expected output. Tag as VERIFY steps."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/07-validation.md && echo 'exists'"
    expect: "exists"
dependencies: [3, 12]
passes: false
status: todo
notes: ""
```

### Task 17
```yaml
id: 17
category: documentation
priority: 2
description: "Create docs/08-operations.md — Ongoing maintenance guide. Include: monthly cost estimates (server ~$10 + API ~$48-65 = ~$58-75/month), cost reduction levers (run DEVIL only on targets scoring 14+, reduce SCOUT to 3x/week), memory maintenance (keep MEMORY.md under 2000 words, use topic files, monitor with wc -w), log monitoring, when to upgrade server, backup schedule, how to add new PubMed queries, how to update scoring framework, how to handle OpenClaw updates (npm update -g openclaw@latest)."
validations:
  - run: "test -f /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/docs/08-operations.md && echo 'exists'"
    expect: "exists"
dependencies: []
passes: false
status: todo
notes: ""
```

### Task 18
```yaml
id: 18
category: documentation
priority: 1
description: "Update README.md — Replace the placeholder with a proper overview. Include: project purpose (1 paragraph), directory structure with descriptions, quick start (3 steps: read architecture, provision server, follow install guide), key corrections from original plan (JSON5 not YAML, npm not curl, etc.), link to each doc. Keep concise — this is the entry point for the executing Claude instance."
validations:
  - run: "grep -c '01-architecture' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/README.md"
    expect: "1"
  - run: "grep -c 'JSON5' /Users/kjqv564/Documents/claude-projects/cora-openclaw-setup/README.md"
    expect: "1"
dependencies: [1, 2, 3, 4]
passes: false
status: todo
notes: ""
```
