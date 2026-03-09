# CORA OpenClaw Setup

Complete handover package for deploying **CORA** (Colorectal Oncology Research Agent) on OpenClaw. Designed to be executed by a Claude instance on a Hetzner VPS, with human steps clearly marked.

## What is CORA?

An autonomous 6-agent system that monitors the CRC preclinical literature across 16 data sources, scores novel drug targets on a 9-dimension rubric (/45), and delivers structured dossiers via Notion + daily briefs via Telegram. Runs on a single $10/month Hetzner server with LLM API costs via OpenRouter (governed by daily spend cap).

## Quick Start

1. Read `docs/01-architecture.md` first -- it's the map
2. Follow docs 02-08 in order (09 is API reference)
3. Steps tagged `[HUMAN]` require manual action; `[AUTO]` can be executed by the deploying agent; `[VERIFY]` must be checked before proceeding

## Directory Structure

```
cora-openclaw-setup/
|
|-- README.md                          # This file
|
|-- config/
|   |-- openclaw.json                  # Complete JSON5 config (6 agents, Telegram, cron)
|
|-- agents/
|   |-- cora-soul.md                   # CORA coordinator persona (the key file)
|   |-- scout-lit-soul.md              # SCOUT-LIT literature surveillance
|   |-- scout-data-soul.md             # SCOUT-DATA structured database queries
|   |-- analyst-soul.md                # ANALYST data extraction
|   |-- devil-soul.md                  # DEVIL falsification specialist (8 challenges)
|   |-- patent-soul.md                 # PATENT competitive intelligence
|
|-- science/
|   |-- crc-framework.md               # CRC biology reference (founding mutations, CMS, classes)
|   |-- scoring-rubric.md              # 9-dimension /45 scoring system + gates
|   |-- query-library.md               # All PubMed + API queries (18 groups)
|   |-- id-reference.md                # CRC ID quick-lookup (Entrez, Ensembl, EFO, study IDs)
|
|-- docs/
|   |-- 01-architecture.md             # System overview, data flow, corrections table
|   |-- 02-infrastructure.md           # Hetzner CX32 setup, hardening
|   |-- 03-openclaw-install.md         # OpenClaw install, workspace creation
|   |-- 04-integrations.md             # OpenRouter, Telegram, Notion, PubMed
|   |-- 05-workflows.md               # Cron job registration (all CLI commands)
|   |-- 06-security.md                 # Docker, firewall, supply chain, audit
|   |-- 07-validation.md              # 13 post-setup verification tests
|   |-- 08-operations.md              # Costs, maintenance, monitoring, backup
|   |-- 09-api-reference.md           # 16 APIs (PubMed through STRING) + connectivity tests
|   |-- 09-post-deploy-changes.md     # Changes made after initial deployment
|   |-- plans/                         # Architecture plans and design docs
|
|-- research/
|   |-- 00-verified-facts.md           # Ground truth: verified from GitHub source
|   |-- 01-openclaw-platform.md        # Platform fact-check results
|   |-- 03-security.md                 # Security research findings
|   |-- 04-drug-discovery-ai.md        # Drug discovery AI improvements
|   |-- 05-best-practices.md           # OpenClan best practices
|   |-- source-scientific-framework.md # Original scientific planning corpus
```

## Key Corrections from Original Plan

| Original Claim | Reality |
|---|---|
| Config is YAML | **JSON5** (`~/.openclaw/openclaw.json`) |
| Install via curl pipe bash | **`npm install -g openclaw@latest`** |
| Skills install via `openclaw skills install` | **`npx openclawskill install <name>`** |
| ClawHub at clawhub.com | **openclawskill.ai** |
| Scheduler in config file | **CLI: `openclaw cron add`** |
| Agent-to-agent enabled by default | **Must set `tools.agentToAgent.enabled: true`** |

## Estimated Monthly Cost

| Category | Cost |
|---|---|
| Hetzner CX32 | ~$10 |
| LLM APIs (OpenRouter) | ~$55-65 |
| **Total** | **~$65-75** |

All 16 external data APIs (PubMed, PMC OA, Europe PMC, Semantic Scholar, GTEx, PubChem, NCBI Gene, ClinVar, ChEMBL, UniProt, GDC/TCGA, DepMap, cBioPortal, Open Targets, HPA, STRING) are free. Telegram and Notion APIs are also free at CORA's volume.

## For the Executing Agent

- Start with `docs/01-architecture.md`
- Deploy `config/openclaw.json` to `~/.openclaw/openclaw.json`
- Deploy each `agents/*-soul.md` to the corresponding `~/.openclaw/workspace-<agent>/SOUL.md`
- Register cron jobs from `docs/05-workflows.md`
- Run all 13 validation tests from `docs/07-validation.md`
- The `science/` directory is reference material -- agents read it but don't deploy it

## Human Steps Required

Before the deploying agent can proceed, you (the human) must:

1. **Create a Hetzner Cloud account** and provision a CX32 server
2. **Create an OpenRouter API key** at openrouter.ai and set budget caps
3. **Create a Telegram bot** via @BotFather and get your user ID
4. **Create a Notion integration** and database with the schema in `docs/04-integrations.md`
5. **Provide tokens** to the deploying agent for insertion into `openclaw.json`
