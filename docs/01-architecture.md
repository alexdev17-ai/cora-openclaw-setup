# CORA System Architecture

> **Audience:** An executing Claude instance that will deploy this system on a Hetzner server.
> Read this document first. It is the map. The territory is in `research/` and the step-by-step guides that follow in `docs/02-*.md` onward.

---

## 1. System Overview

CORA (Colorectal Oncology Research Agent) is an autonomous literature surveillance system that monitors the scientific landscape for novel preclinical drug targets in colorectal cancer. It exists because a single researcher cannot read the ~700 relevant abstracts published per week across PubMed, bioRxiv, patent filings, and clinical trial registries. CORA does not replace scientific judgment -- it compresses the firehose into a ranked shortlist and writes structured dossiers for targets that pass a 9-dimension scoring rubric (/45 points).

The system is built on OpenClaw, an open-source multi-agent gateway (TypeScript/Node.js, MIT license), running on a single Hetzner VPS. Five specialised agents coordinate through OpenClaw's inter-agent messaging (`sessions_send`), each with its own workspace, model assignment, and tool permissions. All LLM inference is routed through OpenRouter -- no local GPU required.

The end user is a single researcher in CRC drug target identification. They interact with CORA exclusively through Telegram (daily briefs, ad-hoc queries) and receive structured dossiers in Notion. The system operates autonomously on a daily cron cycle, escalating only when it finds something worth human attention.

---

## 2. Architecture Diagram

```
+------------------------------------------------------------------+
|  Hetzner CX32  (4 vCPU / 8 GB RAM / Ubuntu 24.04)               |
|                                                                    |
|  +-------------------------------------------------------------+  |
|  |  OpenClaw Gateway  v2026.3.7  (port 18789)                  |  |
|  |                                                               |  |
|  |   +----------+    sessions_send    +----------+              |  |
|  |   |  SCOUT   |<------------------>|   CORA   |              |  |
|  |   | Gemini   |                    | Kimi K2.5|              |  |
|  |   | Flash    |                    | (coord.) |              |  |
|  |   +----------+                    +----+-----+              |  |
|  |                                        |                     |  |
|  |   +----------+    sessions_send        |  sessions_send      |  |
|  |   | ANALYST  |<-----------------------+---+                 |  |
|  |   | MiniMax  |                        |   |                 |  |
|  |   | -01      |                        |   |                 |  |
|  |   +----------+                        |   |                 |  |
|  |                                       |   |                 |  |
|  |   +----------+    sessions_send       |   |  sessions_send  |  |
|  |   |  DEVIL   |<----------------------+   |                 |  |
|  |   | Kimi K2.5|                            |                 |  |
|  |   +----------+                            |                 |  |
|  |                                           |                 |  |
|  |   +----------+    sessions_send           |                 |  |
|  |   | PATENT   |<--------------------------+                 |  |
|  |   | Gemini   |                                              |  |
|  |   | Flash    |                                              |  |
|  |   +----------+                                              |  |
|  |                                                               |  |
|  +-------------------------------------------------------------+  |
|                                                                    |
+------------------------------------------------------------------+
         |              |              |             |
         v              v              v             v
   +-----------+  +-----------+  +----------+  +-----------+
   | OpenRouter|  | PubMed /  |  | Lens.org |  | Telegram  |
   | API       |  | bioRxiv / |  | (patents)|  | Bot API   |
   | (3 LLMs)  |  | Europe PMC|  |          |  |           |
   +-----------+  | Sem.Schol.|  +----------+  +-----------+
                  +-----------+                      |
                                                     v
                                               +-----------+
                                               |  Notion   |
                                               |  (dossier |
                                               |  storage) |
                                               +-----------+
```

### Agent Roles

| Agent | Model | Role | Key Constraints |
|---|---|---|---|
| **CORA** | Kimi K2.5 | Coordinator. Receives tasks, owns target registry, runs 9-dimension scoring, writes dossiers, sends daily briefs. | Default agent. Bound to Telegram channel. |
| **SCOUT** | Gemini Flash | Literature surveillance. Runs PubMed/bioRxiv queries, triages ~700 abstracts/week, flags candidates for deep read. | Read-only sandbox. No file write access. |
| **ANALYST** | MiniMax-01 | Data extraction. Deep-reads flagged papers (full text when available), extracts structured evidence tables. | Long-context model (handles full papers). |
| **DEVIL** | Kimi K2.5 | Falsification. Applies 5 CRC-specific challenges to every candidate target. Issues red/yellow/green verdicts. | Adversarial by design. Cannot approve targets. |
| **PATENT** | Gemini Flash | Competitive intelligence. Sweeps Lens.org patents, ClinicalTrials.gov, ChEMBL for existing programs on candidate targets. | Read-only sandbox. |

---

## 3. Data Flow

```
PubMed / bioRxiv / Europe PMC
         |
         v
    SCOUT (triage)
    - Runs query library (~20 queries)
    - Filters by relevance, date, model system quality
    - Output: deep-read queue (paper IDs + brief rationale)
         |
         v
    ANALYST (extract)
    - Deep-reads full papers from queue
    - Extracts: target, mechanism, model system, CRC subtype, findings
    - Output: structured evidence records -> target registry
         |
         v
    CORA (score + reason)
    - Applies 7-step reasoning protocol
    - Scores on 9 dimensions (/45)
    - Tier assignment: 1 (dossier-ready) / 2 (watching) / 3 (monitoring) / 4 (deprioritised)
    - Output: scored target record
         |
         v
    DEVIL (falsify)
    - 5 CRC-specific challenges (cell line artefact, redundancy, normal tissue, immune status, MSS/MSI conflation)
    - Verdict: red / yellow / green
    - Output: falsification report appended to target record
         |
         v
    CORA (final decision)
    - Tier 1 targets (>=28/45, green/yellow DEVIL verdict) -> Notion dossier
    - All tiers -> daily Telegram brief
         |
         +--> Notion (structured dossier, 10-section format)
         +--> Telegram (daily brief + ad-hoc query interface)
```

### Parallel Flows

- **PATENT** runs weekly sweeps independently and feeds results into CORA's competitive landscape assessment (scoring dimension 7).
- **Weekly combination matrix**: CORA cross-references all Tier 1-2 targets for combination hypotheses (4 types: parallel pathway block, resistance anticipation, cold-to-hot enabler, modality expansion).
- **Monthly self-education**: ANALYST reads framework/review papers; CORA updates scoring criteria if warranted.

---

## 4. Key Corrections from Original Plan

The original planning documents contained several hallucinated or incorrect claims about OpenClaw. These were identified and corrected through direct verification against the GitHub repository.

| # | Original Claim | Verified Reality | Impact |
|---|---|---|---|
| 1 | Config format is YAML (`config.yaml`) | **JSON5** (`~/.openclaw/openclaw.json`) | All config snippets must be JSON5. Hot-reload on change. Strict schema validation. |
| 2 | Install via `curl -fsSL https://openclaw.ai/install.sh \| bash` | **`npm install -g openclaw@latest`** then `openclaw onboard --install-daemon` | Requires Node.js >= 22 installed first. |
| 3 | Skills install via `openclaw skills install` | **`npx openclawskill install <name>`** | Different CLI command entirely. |
| 4 | ClawHub marketplace at clawhub.com | **openclawskill.ai** (clawhub.com redirects elsewhere) | Use correct URL for skill discovery. |
| 5 | Scheduler configured as YAML block in config | **Cron via CLI**: `openclaw cron add --name "..." --cron "0 3 * * *" ...` | Cron jobs are imperative, not declarative. |
| 6 | Model routing by task type | **Model assigned per agent** (`model.primary` in agent config) | Each agent gets exactly one model. |
| 7 | Notion as native OpenClaw integration | **Notion via skill** (notion-writer from ClawHub) or HTTP tool | Must install skill or grant HTTP access. |
| 8 | Agent-to-agent messaging enabled by default | **Must explicitly enable** `tools.agentToAgent.enabled: true` | System will not work without this flag. |

---

## 5. Technology Stack

### Core Platform
- **OpenClaw v2026.3.7** -- TypeScript/Node.js, MIT license, 278K GitHub stars
- **Config:** JSON5 at `~/.openclaw/openclaw.json` (hot-reload, strict schema validation)
- **Diagnostics:** `openclaw doctor` / `openclaw doctor --fix`
- **Node.js >= 22** required

### LLMs (via OpenRouter)
| Model | Agent(s) | Why This Model |
|---|---|---|
| Kimi K2.5 (`moonshotai/kimi-k2.5`) | CORA, DEVIL | Strong reasoning, good at structured scientific analysis |
| MiniMax-01 (`minimax/minimax-01`) | ANALYST | Long context window for full-paper reading |
| Gemini Flash (`google/gemini-2.5-flash`) | SCOUT, PATENT | Fast and cheap for high-volume triage and search |

### Infrastructure
- **Hetzner CX32** -- 4 vCPU, 8 GB RAM, 80 GB disk, Ubuntu 24.04 LTS
- **Gateway port:** 18789, **Bridge port:** 18790

### External Services
| Service | Purpose | Auth |
|---|---|---|
| OpenRouter | LLM inference for all 3 models | API key |
| PubMed / E-utilities | Literature search (primary) | API key (optional but recommended for rate limits) |
| Semantic Scholar | Citation graph, related papers | API key |
| Europe PMC | Preprint search | No auth required |
| Lens.org | Patent search | API key |
| Telegram Bot API | User interaction (daily briefs, queries) | Bot token |
| Notion API | Dossier storage | Integration token |

### Security
- `chmod 600` on `openclaw.json` and `paired.json`
- Per-agent sandboxing (`sandbox.mode: "all"`, `sandbox.scope: "agent"`)
- Tool allow/deny lists per agent (SCOUT and PATENT are read-only)
- `cap_drop: [NET_RAW, NET_ADMIN]` if running via Docker
- Config hash baseline for drift detection
- Reference: `slowmist/openclaw-security-practice-guide`

---

## 6. Dependency Graph

Each step is tagged with who/what executes it. Steps at the same indentation level within a parent are sequential -- you must complete each before the next.

```
Hetzner VPS provisioning .......................... [HUMAN]
  |
  +-> Server hardening (firewall, SSH keys, fail2ban) [AUTO]
  |     |
  |     +-> Node.js 22 install (via NodeSource) ..... [AUTO]
  |           |
  |           +-> OpenClaw install (npm -g) .......... [AUTO]
  |                 |
  |                 +-> openclaw.json deploy .......... [AUTO]
  |                       |
  |                       +-> Agent workspaces + SOUL.md files [AUTO]
  |                             |
  |                             +-> Telegram bot creation .... [HUMAN]
  |                             |     |
  |                             |     +-> Telegram config in openclaw.json [AUTO]
  |                             |
  |                             +-> Notion integration setup . [HUMAN]
  |                             |     |
  |                             |     +-> Notion skill install + config .. [AUTO]
  |                             |
  |                             +-> OpenRouter API key ................ [HUMAN]
  |                                   |
  |                                   +-> Cron job registration ....... [AUTO]
  |                                         |
  |                                         +-> Validation tests ...... [VERIFY]
```

**Critical path:** Hetzner -> hardening -> Node.js -> OpenClaw -> config -> workspaces -> cron -> validation. The three HUMAN steps (Telegram, Notion, OpenRouter) can be done in parallel at any point before cron registration, but their tokens must be in `openclaw.json` before the cron jobs run.

---

## 7. Step Tags Legend

Every step in the deployment guides (`docs/02-*.md` onward) is tagged with exactly one of these labels:

| Tag | Executor | Meaning | Example |
|---|---|---|---|
| `[HUMAN]` | The user, manually | Requires human action that cannot be automated: account creation, API key generation, payment, policy decisions. | Creating a Telegram bot via BotFather. |
| `[AUTO]` | The executing Claude instance | Can be run via terminal commands. The deploying agent should execute these directly. | `npm install -g openclaw@latest` |
| `[VERIFY]` | The executing Claude instance | Run a specific command and confirm the output matches expected result before proceeding. If verification fails, stop and diagnose. | `openclaw doctor` should report all green. |

**Rules for the executing agent:**
- Never skip a `[VERIFY]` step. A failed verification means something upstream is broken.
- For `[HUMAN]` steps: output clear instructions for the user, then wait for confirmation before proceeding.
- For `[AUTO]` steps: execute and check exit code. Non-zero exit = stop and diagnose.

---

## 8. Monthly Cost Summary

| Category | Item | Cost/Month |
|---|---|---|
| **Server** | Hetzner CX32 (4 vCPU, 8 GB, Ubuntu 24.04) | ~$10 |
| **LLM - SCOUT** | Gemini Flash, ~8M in + 1M out tokens (abstract triage) | ~$5 |
| **LLM - ANALYST** | MiniMax-01, ~65M in + 6.5M out tokens (deep reads + self-education) | ~$20 |
| **LLM - CORA** | Kimi K2.5, ~9M in + 4.5M out tokens (scoring, briefs, combinations) | ~$18 |
| **LLM - DEVIL** | Kimi K2.5, ~5M in + 2.5M out tokens (falsification) | ~$10 |
| **LLM - PATENT** | Gemini Flash, ~3M in + 0.5M out tokens (patent/CT.gov sweeps) | ~$2 |
| | | |
| **API subtotal** | | **~$55-65** |
| **Total** | | **~$65-75** |

External APIs (PubMed, Semantic Scholar, Lens.org) are free at the volumes CORA uses. Telegram Bot API is free. Notion API is free for a single integration.

---

## Document Index

| File | Status | Contents |
|---|---|---|
| `docs/01-architecture.md` | **This file** | System overview, architecture, data flow, corrections, stack, costs |
| `docs/02-server-setup.md` | Planned | Hetzner provisioning, hardening, Node.js install |
| `docs/03-openclaw-install.md` | Planned | OpenClaw install, config file, agent workspaces |
| `docs/04-agent-config.md` | Planned | SOUL.md files, tool permissions, sandbox settings |
| `docs/05-integrations.md` | Planned | Telegram, Notion, OpenRouter setup |
| `docs/06-cron-and-validation.md` | Planned | Cron jobs, validation tests, go/no-go checklist |
| `research/00-verified-facts.md` | Complete | All verified OpenClaw facts (source of truth) |
| `research/source-scientific-framework.md` | Complete | CORA's scientific worldview, scoring rubric, query library |
