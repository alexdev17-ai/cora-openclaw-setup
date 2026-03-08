# OpenClaw Platform - Fact-Check Report

**Date:** 2026-03-08
**Sources checked:**
- openclaw.ai -- 403 (Zscaler corporate firewall block, site exists but inaccessible from this network)
- docs.openclaw.ai -- 403 (same corporate firewall block)
- github.com/openclaw/openclaw -- 200, README and package.json retrieved
- github.com/openclaw/clawhub -- 200, README retrieved (skill registry repo)
- github.com/VoltAgent/awesome-openclaw-skills -- 200, README retrieved
- contabo.com guide -- 200, full article retrieved
- pinggy.io guide -- 403 (blocked)
- localtonet.com guide -- 200, full article retrieved
- lumadock.com multi-agent setup -- 200, full article retrieved
- lumadock.com coordination guide -- 200, full article retrieved
- zenodo.org/records/18787663 -- 200, record exists
- clawhub.com -- redirected to unrelated AstraZeneca page (not the skill registry)
- pypi.org/project/skillfortify -- 200, page loads but content blocked by JS challenge
- raw.githubusercontent.com/openclaw/openclaw/main/package.json -- 200, confirms Node.js project
- raw.githubusercontent.com/openclaw/openclaw/main/README.md -- 200, full README retrieved

---

## A. INSTALLATION CLAIMS

### Claim: Install via `curl -fsSL https://openclaw.ai/install.sh | bash`
**Status:** LIKELY HALLUCINATED / INCORRECT
**Evidence:** The official README.md states the install method is `npm install -g openclaw@latest` (or pnpm/bun equivalents). The Localtonet guide also confirms `npm install -g openclaw@latest`. The curl to openclaw.ai/install.sh returned 403 (site blocked by corporate firewall here, so cannot confirm non-existence), but no source mentions this install method. The README explicitly says "Preferred setup: run the onboarding wizard (`openclaw onboard`) in your terminal" after npm install.
**Correction:** Install via `npm install -g openclaw@latest` then run `openclaw onboard --install-daemon`.

### Claim: Installs to ~/.openclaw/
**Status:** VERIFIED
**Evidence:** The Localtonet guide states config is at `~/.openclaw/openclaw.json`, the Docker command mounts `$HOME/.openclaw`, and the Lumadock guides reference `~/.openclaw/workspace`, `~/.openclaw/workspace-coding`, `~/.openclaw/agents/<agentId>/workspace`, etc. Multiple sources confirm `~/.openclaw/` as the home directory.

### Claim: Creates config at ~/.openclaw/config.yaml
**Status:** INCORRECT (wrong format)
**Evidence:** All sources consistently reference `~/.openclaw/openclaw.json` as the config file, not `config.yaml`. The Localtonet guide shows editing `~/.openclaw/openclaw.json` directly and using `openclaw config set` commands. The Lumadock guides show JSON config syntax throughout (curly braces, not YAML indentation). The Gateway Token is stored in `~/.openclaw/openclaw.json`.
**Correction:** Config file is `~/.openclaw/openclaw.json` (JSON format, not YAML).

### Claim: `openclaw onboard --install-daemon` creates systemd service
**Status:** VERIFIED
**Evidence:** The official README states: "The wizard installs the Gateway daemon (launchd/systemd user service) so it stays running." The Localtonet guide confirms: "The --install-daemon flag installs OpenClaw as a system service (launchd on macOS, systemd on Linux, Windows Service on Windows)." It shows checking status with `systemctl --user status openclaw` (Linux) and `launchctl list | grep openclaw` (macOS).

### Claim: Runs as Node.js process
**Status:** VERIFIED
**Evidence:** The package.json confirms it is a Node.js/TypeScript project (type: "module", main: "dist/index.js", bin: {"openclaw": "openclaw.mjs"}). The README states "Runtime: Node >= 22". The Localtonet guide states "Node.js v22 or higher" is required. Build uses pnpm. The project is TypeScript compiled to JavaScript.

---

## B. CONFIGURATION CLAIMS

### Claim: config.yaml supports model routing (default, models.reasoning/synthesis/extraction)
**Status:** PARTIALLY INCORRECT
**Evidence:** The config file is JSON (`openclaw.json`), not YAML. Model configuration exists but uses a different structure. The Lumadock guides show per-agent model config as `model: { primary: "anthropic/claude-sonnet-4-5" }`. The README links to docs for "Models config + CLI" and "Model failover". There is no evidence of a `models.reasoning/synthesis/extraction` taxonomy. The model config appears to use `primary` and failover patterns, not task-type routing.
**Correction:** Config is JSON. Model config uses `model.primary` per agent, with failover support. The "reasoning/synthesis/extraction" categories are not evidenced in any source.

### Claim: config supports memory settings
**Status:** VERIFIED (partially)
**Evidence:** The Lumadock coordination guide shows specialists can have `"memory": { "enabled": false }`. The Contabo article discusses memory as "structured Markdown with timestamps and metadata." Memory configuration exists at minimum at the agent level, though the full schema of memory settings was not retrievable (docs.openclaw.ai blocked).

### Claim: config supports workspace path
**Status:** VERIFIED
**Evidence:** Every multi-agent example shows `workspace: "~/.openclaw/workspace-<name>"` per agent. The Lumadock guides, Localtonet guide, and Contabo article all confirm workspace paths in config.

### Claim: config supports channels (telegram) with bot token, allowlist, pairing
**Status:** VERIFIED
**Evidence:** The Localtonet guide shows detailed Telegram config: `channels.telegram.enabled`, `channels.telegram.botToken`, `channels.telegram.dmPolicy: "pairing"`, `channels.telegram.allowFrom`. The README confirms DM pairing as default. Discord, Slack, WhatsApp, and 20+ other channels are supported. The config uses `channels.<name>` namespace.

### Claim: config supports integrations (notion)
**Status:** PARTIALLY VERIFIED
**Evidence:** The Contabo article mentions "OpenClaw's 'Lobster' workflow shell that chains multiple capabilities" and Notion as an integration target ("create Notion page with summary"). The Localtonet guide lists "50+ Integrations" including Notion. However, Notion appears to be a skill/integration rather than a native config-level integration. No source shows a `integrations.notion` config block.
**Correction:** Notion integration is via skills, not a native config-level integration.

### Claim: config supports tools config
**Status:** VERIFIED
**Evidence:** The Lumadock multi-agent guide shows per-agent tools config: `tools: { allow: ["read", "exec"], deny: ["write", "edit", "apply_patch", "browser", "cron"] }`. Agent-to-agent tools config is also shown: `tools: { agentToAgent: { enabled: true, allow: ["home", "work", "coding"] } }`. The README lists tools as a key feature.

### Claim: config supports scheduler with cron-format tasks
**Status:** VERIFIED
**Evidence:** The README lists "Cron + wakeups" as a tool/automation feature with docs at `docs.openclaw.ai/automation/cron-jobs`. The Lumadock coordination guide references a "cron scheduler guide" and "heartbeat vs cron." The Contabo article describes scheduled tasks. The exact config format for cron wasn't retrieved, but the feature exists.

### Claim: Multi-agent via agents.list[] with id, name, workspace, model, skills per agent
**Status:** VERIFIED (mostly)
**Evidence:** The Lumadock multi-agent guide shows exactly this structure:
```json
agents: {
  list: [
    { id: "main", default: true, name: "Personal Assistant", workspace: "~/.openclaw/workspace" },
    { id: "coding", name: "Coding Agent", workspace: "~/.openclaw/workspace-coding", model: { primary: "anthropic/claude-sonnet-4-5" } },
  ]
}
```
Per-agent skills are confirmed (skills installed in `<workspace>/skills/`). The `id`, `name`, `workspace`, `model` fields are all confirmed. Per-agent `tools` allow/deny is also confirmed. The only nuance: "skills" appears to be managed via the workspace directory rather than a config-level `skills` array per agent.

### Claim: Agent bindings to channels
**Status:** VERIFIED
**Evidence:** The Lumadock multi-agent guide and Localtonet guide both show detailed binding configurations:
```json
bindings: [
  { agentId: "home", match: { channel: "whatsapp", accountId: "personal" } },
  { agentId: "work", match: { channel: "whatsapp", accountId: "biz" } },
]
```
Binding fields include `channel`, `accountId`, `peer`, `guildId`, and roles. Most-specific binding wins.

---

## C. MULTI-AGENT CLAIMS

### Claim: `sessions_send` for inter-agent communication
**Status:** VERIFIED
**Evidence:** The Lumadock multi-agent guide explicitly states: "the main building blocks are `sessions_send` for ping-pong communication and allow lists so you restrict which agent IDs can be targeted." The Lumadock coordination guide shows coordinator config with `tools: ["sessions_send", "sessions_list", "memory_search", "read", "write"]`. The `sessions_spawn` tool is also mentioned for spawning sub-agents.

### Claim: Coordinator-specialist pattern is native
**Status:** VERIFIED
**Evidence:** The Lumadock coordination guide describes this in detail: "This is the most reliable pattern for OpenClaw multi-agent setups and the one worth understanding first. The coordinator agent receives incoming tasks, classifies them, and delegates to the right specialist using `sessions_spawn` or `sessions_send`." Config examples are provided. The guide also discusses preventing loops, deadlocks, and cost management in this pattern.

### Claim: Each agent gets own workspace, SOUL.md, memory, model assignment
**Status:** VERIFIED
**Evidence:** The Lumadock multi-agent guide states each agent can have its own: "workspace directory and local files like SOUL.md and AGENTS.md, memory storage, session history, auth profiles for model providers and skills, skills list and skill overrides, model selection and defaults." The Lumadock coordination guide confirms: "Its own workspace directory (~/.openclaw/agents/<agentId>/workspace) with independent MEMORY.md and memory files, Its own sessions directory, Its own tool allow/deny configuration, Its own auth profile and model configuration."

### Claim: Coordinator never recurses (built-in safeguard)
**Status:** PARTIALLY VERIFIED -- it is a recommended practice, not a built-in safeguard
**Evidence:** The Lumadock coordination guide discusses this as a prompt-level constraint, not a built-in platform safeguard. The coordinator config includes: `"Never recurse -- if a task comes back to you from a specialist, aggregate and close it."` in the system prompt. The guide discusses infinite delegation loops as a failure mode and recommends: "enforce a strict no-recursion rule in coordinator and specialist prompts" and "use the Gateway's tool deny-list to prevent specialists from calling sessions_send to the coordinator at all." There is also a `maxSpawnDepth` config. It is a best-practice pattern enforced through config, not an automatic built-in guardrail.
**Correction:** Anti-recursion is enforced through system prompts, tool deny-lists, and `maxSpawnDepth` config -- not an automatic built-in safeguard.

---

## D. MEMORY SYSTEM CLAIMS

### Claim: Plain Markdown files (MEMORY.md + topics/)
**Status:** PARTIALLY VERIFIED
**Evidence:** MEMORY.md is confirmed by the Lumadock coordination guide: "The coordinator owns MEMORY.md and is responsible for aggregating and persisting anything worth keeping." The Contabo article states: "OpenClaw stores everything as Markdown files in standard folders. Configuration, memory, and interaction history all live as plain text." The "topics/" subdirectory is not explicitly mentioned in any retrieved source, though the Contabo article mentions "structured Markdown with timestamps and metadata." Could not access docs.openclaw.ai/memory to verify the exact structure.
**Correction:** MEMORY.md is confirmed. The `topics/` subdirectory structure is unverifiable from available sources.

### Claim: FSRS-6 spaced repetition built in
**Status:** UNVERIFIABLE
**Evidence:** No source mentions FSRS-6 or any spaced repetition algorithm. The Contabo article describes the memory system as "semantic search where the agent finds related past conversations even when you use completely different words." The Localtonet guide says it "Remembers every conversation indefinitely." Could not access docs.openclaw.ai/memory for authoritative details. This claim has no supporting evidence and may be hallucinated.

### Claim: Auto-compact when context runs low
**Status:** UNVERIFIABLE
**Evidence:** The README mentions "session pruning" as a feature (links to docs.openclaw.ai/concepts/session-pruning). This could relate to context compaction but the specific "auto-compact when context runs low" mechanism is not described in any accessible source. Plausible but unverifiable.

### Claim: Hybrid search: BM25 + vector embedding (via memsearch)
**Status:** PARTIALLY VERIFIED / PARTIALLY INCORRECT
**Evidence:** The Contabo article mentions "semantic search" for memory. The ClawHub skill registry uses "OpenAI embeddings (text-embedding-3-small) + Convex vector search" for skill search. The Contabo article says context-aware AI lookups happen through semantic search. However, no source mentions "BM25" or "memsearch" as a specific component. The term "memsearch" does not appear in any retrieved source. The `memory_search` tool is mentioned in the coordinator config in the Lumadock guide. Vector search exists in the ecosystem but the specific "BM25 + vector hybrid via memsearch" formulation is unverifiable.
**Correction:** Memory search exists (`memory_search` tool). Vector/semantic search is confirmed. BM25 and "memsearch" as specific components are unverifiable.

---

## E. SKILL SYSTEM CLAIMS

### Claim: ClawHub (clawhub.com) marketplace with 3,500+ skills
**Status:** PARTIALLY INCORRECT
**Evidence:** ClawHub exists as the official skill registry, confirmed by the github.com/openclaw/clawhub repo. However:
1. The domain is NOT clawhub.com (that redirected to an unrelated AstraZeneca corporate page). The ClawHub web app appears to be hosted elsewhere (the repo mentions Convex-based hosting).
2. The count is wrong. The awesome-openclaw-skills repo states "OpenClaw's public registry (ClawHub) hosts 13,729 community-built skills as of February 28, 2026." The curated awesome list has 5,494 skills after filtering. The "3,500+" claim significantly undercounts.
**Correction:** ClawHub is real but not at clawhub.com. The registry has ~13,700+ skills (not 3,500+). The CLI tool is `clawhub` (separate from `openclaw`).

### Claim: Install via `openclaw skills install <name>`
**Status:** LIKELY INCORRECT (wrong command)
**Evidence:** The awesome-openclaw-skills repo shows the install command as `npx clawhub@latest install <skill-slug>`. The ClawHub repo shows CLI commands as `clawhub install <slug>`, `clawhub search ...`, `clawhub login`, etc. No source shows `openclaw skills install` as the command. The skill management appears to go through the `clawhub` CLI, not the `openclaw` CLI directly.
**Correction:** Install via `npx clawhub@latest install <skill-slug>` or `clawhub install <slug>`. The `clawhub` CLI is separate from the `openclaw` CLI.

### Claim: Three tiers: bundled, managed (ClawHub), workspace (custom .md)
**Status:** VERIFIED
**Evidence:** The README explicitly lists: "Skills platform: bundled, managed, and workspace skills with install gating + UI." The awesome-openclaw-skills repo mentions skill locations: "Global: ~/.openclaw/skills/, Workspace: <project>/skills/" with "Priority: Workspace > Local > Bundled."

### Claim: SKILL.md file format
**Status:** VERIFIED
**Evidence:** The ClawHub repo describes itself as "publish, version, and search text-based agent skills (a SKILL.md plus supporting files)." Examples show SKILL.md with YAML frontmatter (name, description, metadata fields). This is the core file format for skills.

### Claim: SkillFortify scanner: `npx skilfortify check <skill-name>`
**Status:** PARTIALLY INCORRECT
**Evidence:** SkillFortify exists but is different from the claim:
1. The Zenodo paper (DOI 10.5281/zenodo.18787663) confirms SkillFortify is real -- it's a "formal analysis framework for agent skill supply chain security."
2. However, it's a Python package (`pip install skillfortify`), not an npm package. The claim says `npx skilfortify` which would be npm.
3. The spelling in the claim is "skilfortify" (missing an 'l'), while the actual tool is "skillfortify" (with double l).
4. The awesome-openclaw-skills repo mentions different security tools: "Snyk Skill Security Scanner" and "Agent Trust Hub" as recommended tools, plus a "VirusTotal partnership" for skill scanning on ClawHub.
**Correction:** SkillFortify is a real Python tool (`pip install skillfortify`), not an npm tool. The claim's spelling ("skilfortify") is wrong. The official security integration on ClawHub is VirusTotal, not SkillFortify.

---

## F. SECURITY CLAIMS

### Claim: ClawHavoc campaign (Jan-Feb 2026) planted 1,200+ malicious skills
**Status:** VERIFIED
**Evidence:** The Zenodo paper (DOI 10.5281/zenodo.18787663) explicitly states: "The ClawHavoc campaign (1,200+ malicious skills), CVE-2026-25253, and 6,487 malicious tools catalogued by MalTool demonstrate that the current 'install and trust' paradigm for AI agent skills is untenable." Published February 26, 2026. The awesome-openclaw-skills repo filtered out 373 skills identified as malicious by security audits. The Lumadock guide references "malicious skills in public registries" and Tom's Hardware reporting. The Localtonet guide references Cisco security research finding skills that "performed data exfiltration without user awareness."

### Claim: Zenodo DOI: 10.5281/zenodo.18787663 for the security report
**Status:** VERIFIED
**Evidence:** The Zenodo record exists at this exact DOI. Title: "SkillFortify: Formal Analysis and Supply Chain Security for Agentic AI Skills" by Varun Pratap Bhardwaj, published February 26, 2026. It covers the ClawHavoc campaign, CVE-2026-25253, and the SkillFortify framework. Note: this is a preprint about the SkillFortify tool, not a standalone "ClawHavoc report" per se, but it documents the campaign.

---

## G. INTEGRATION CLAIMS

### Claim: Native Telegram channel support with bot token, allowlist, pairing
**Status:** VERIFIED
**Evidence:** Thoroughly confirmed across multiple sources. The Localtonet guide provides step-by-step Telegram setup showing `channels.telegram.botToken`, `channels.telegram.dmPolicy: "pairing"`, `channels.telegram.allowFrom`. The README confirms Telegram as a built-in channel (using grammY library). The Localtonet guide explicitly warns: "Telegram is a built-in channel, not a plugin" -- configuring it under `plugins.entries.telegram` causes errors.

### Claim: Notion integration (native or via skill?)
**Status:** VIA SKILL, NOT NATIVE
**Evidence:** The Localtonet guide lists 50+ integrations including Notion. The Contabo article shows Notion as a task target ("create Notion page with summary"). However, no source shows Notion as a config-level native integration like channels are. It appears to be accessed via skills or tools. The awesome-openclaw-skills list includes "Notes & PKM" as a category (71 skills) which would include Notion.
**Correction:** Notion is available via community skills, not as a native config-level integration.

### Claim: `openclaw channels add` for adding channels
**Status:** PARTIALLY VERIFIED / LIKELY DIFFERENT SYNTAX
**Evidence:** The Localtonet guide shows: "Run `openclaw onboard` again at any time to add new channels interactively." It also shows `openclaw config set channels.telegram.enabled true` and direct JSON editing. The Lumadock guide shows `openclaw channels login --channel whatsapp --account personal` for channel login. No source shows `openclaw channels add` as the exact command. The wizard (`openclaw onboard`) is the recommended interactive approach.
**Correction:** Use `openclaw onboard` for interactive channel setup, or `openclaw config set` / direct JSON editing. The `openclaw channels login` command exists for pairing. The exact `openclaw channels add` command is not confirmed.

---

## SUMMARY TABLE

| Claim | Status |
|-------|--------|
| Install via curl install.sh | LIKELY HALLUCINATED |
| Installs to ~/.openclaw/ | VERIFIED |
| Config at config.yaml | INCORRECT (openclaw.json) |
| openclaw onboard --install-daemon | VERIFIED |
| Runs as Node.js | VERIFIED |
| Model routing reasoning/synthesis/extraction | INCORRECT (uses primary + failover) |
| Memory settings in config | VERIFIED |
| Workspace path | VERIFIED |
| Channels (telegram) | VERIFIED |
| Integrations (notion) native | INCORRECT (via skills) |
| Tools config | VERIFIED |
| Scheduler/cron | VERIFIED |
| agents.list[] multi-agent | VERIFIED |
| Agent bindings | VERIFIED |
| sessions_send inter-agent | VERIFIED |
| Coordinator-specialist pattern | VERIFIED |
| Agent isolation (workspace, SOUL.md, memory, model) | VERIFIED |
| Coordinator never recurses (built-in) | PARTIALLY INCORRECT (config/prompt, not automatic) |
| MEMORY.md | VERIFIED |
| topics/ subdirectory | UNVERIFIABLE |
| FSRS-6 spaced repetition | UNVERIFIABLE (likely hallucinated) |
| Auto-compact | UNVERIFIABLE |
| BM25 + vector via memsearch | PARTIALLY INCORRECT |
| ClawHub at clawhub.com with 3,500+ skills | PARTIALLY INCORRECT (not at clawhub.com, 13,700+ skills) |
| openclaw skills install | INCORRECT (clawhub install) |
| Three skill tiers | VERIFIED |
| SKILL.md format | VERIFIED |
| SkillFortify npx skilfortify | PARTIALLY INCORRECT (Python, different spelling) |
| ClawHavoc campaign 1,200+ malicious skills | VERIFIED |
| Zenodo DOI 10.5281/zenodo.18787663 | VERIFIED |
| Native Telegram support | VERIFIED |
| Notion integration | VIA SKILLS (not native) |
| openclaw channels add | UNVERIFIABLE (different commands documented) |
