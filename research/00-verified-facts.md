# Verified Facts from Direct GitHub Research

**Date:** 2026-03-08
**Source:** github.com/openclaw/openclaw (official repo, verified via `gh` CLI)

---

## Platform Identity

- **Name:** OpenClaw (formerly Clawdbot, then Moltbot)
- **Creator:** Peter Steinberger
- **GitHub Stars:** 278,783
- **License:** MIT
- **Language:** TypeScript (Node.js)
- **Latest Version:** v2026.3.7 (released 2026-03-08)
- **Node requirement:** >= 22

## Installation (CORRECTED)

```bash
# CORRECT (from official README):
npm install -g openclaw@latest
openclaw onboard --install-daemon

# WRONG (hallucinated in original plan):
# curl -fsSL https://openclaw.ai/install.sh | bash  <-- NOT THE INSTALL METHOD
```

## Config Format (CRITICAL CORRECTION)

- **File:** `~/.openclaw/openclaw.json` (JSON5, NOT YAML)
- **NOT** `config.yaml` as the original plan states
- JSON5 supports comments and trailing commas
- Hot-reload on file changes
- Strict schema validation (gateway refuses to start on invalid config)
- Diagnostic: `openclaw doctor` and `openclaw doctor --fix`

## Multi-Agent (VERIFIED from docs/concepts/multi-agent.md)

Each agent is a fully isolated "brain" with its own:
- Workspace (files, SOUL.md, AGENTS.md, USER.md)
- State directory (`agentDir`) for auth profiles
- Session store under `~/.openclaw/agents/<agentId>/sessions`
- Per-agent model, sandbox, and tool restrictions

### Config structure (JSON5):
```json5
{
  agents: {
    list: [
      {
        id: "cora",
        default: true,
        name: "CORA",
        workspace: "~/.openclaw/workspace-cora",
        model: { primary: "moonshotai/kimi-k2.5" },
      },
      {
        id: "scout",
        name: "SCOUT",
        workspace: "~/.openclaw/workspace-scout",
        model: { primary: "google/gemini-2.5-flash" },
      },
    ],
  },
  bindings: [
    { agentId: "cora", match: { channel: "telegram" } },
  ],
}
```

### Agent-to-agent communication:
```json5
{
  tools: {
    agentToAgent: {
      enabled: true,   // OFF by default, must be explicitly enabled
      allow: ["cora", "scout", "analyst", "devil", "patent"],
    },
  },
}
```

### sessions_send (VERIFIED from docs/concepts/session-tool.md):
- Parameters: `sessionKey` (required), `message` (required), `timeoutSeconds` (optional)
- `timeoutSeconds = 0`: fire-and-forget
- `timeoutSeconds > 0`: wait for completion, returns reply
- Reply-back loop prevents infinite ping-pong via `REPLY_SKIP`
- Messages tagged with `provenance.kind = "inter_session"`

### Per-agent sandbox (available since v2026.1.6):
```json5
{
  agents: {
    list: [
      {
        id: "scout",
        sandbox: {
          mode: "all",
          scope: "agent",
        },
        tools: {
          allow: ["read", "exec", "sessions_send"],
          deny: ["write", "edit", "apply_patch"],
        },
      },
    ],
  },
}
```

## Cron Jobs (VERIFIED)

- Configured via CLI: `openclaw cron add --name "..." --cron "0 3 * * *" ...`
- Config section: `cron: { enabled: true, store: "~/.openclaw/cron/cron.json", maxConcurrentRuns: 2 }`
- Supports: `--tz`, `--session "isolated"`, `--channel`, `--to`, `--timeout-seconds`
- NOT a YAML scheduler block as the original plan showed

## Channels (VERIFIED)

### Telegram:
```json5
{
  channels: {
    telegram: {
      enabled: true,
      botToken: "123456:ABC...",
      dmPolicy: "pairing",   // pairing | allowlist | open | disabled
      allowFrom: ["tg:123456789"],
    },
  },
}
```

Per-agent Telegram bots use `accounts`:
```json5
{
  channels: {
    telegram: {
      accounts: {
        default: { botToken: "...", dmPolicy: "pairing" },
        alerts: { botToken: "...", dmPolicy: "allowlist", allowFrom: ["tg:123"] },
      },
    },
  },
}
```

## Docker (VERIFIED)

- Official Dockerfile and docker-compose.yml exist in the repo
- Gateway port: 18789, Bridge port: 18790
- Sandbox support via Docker socket mount (optional)
- `cap_drop: [NET_RAW, NET_ADMIN]` and `security_opt: [no-new-privileges:true]`
- Community Docker images: coollabsio/openclaw, 4Players/openclaw-docker, etc.

## Security (VERIFIED from community repos)

### Key repos:
- `slowmist/openclaw-security-practice-guide` — 3-tier defense matrix (Pre/In/Post action)
- `2pidata/openclaw-security-guard` — CLI scanner + dashboard (`npm install -g openclaw-security-guard`)
- `adibirzu/openclaw-security-monitor` — detects ClawHavoc, AMOS stealer, CVE-2026-25253

### ClawHavoc: VERIFIED
- Zenodo DOI 10.5281/zenodo.18787663 exists
- Multiple security repos reference it
- `adibirzu/openclaw-security-monitor` explicitly lists "ClawHavoc" detection

### Security best practices (from slowmist guide):
- Red Line commands: destructive ops, credential tampering, data exfil, code injection
- Yellow Line commands: sudo, env mods, docker run, iptables, openclaw cron changes
- Nightly audit with 13 core metrics
- Git-based memory backup (disaster recovery)
- `chmod 600` on openclaw.json and paired.json
- Config hash baselines

## Memory System (VERIFIED)

- Plain Markdown files: `~/.openclaw/MEMORY.md` + `~/.openclaw/memory/*.md`
- Topics loaded on demand (not all at startup)
- FSRS-6 spaced repetition via `cognitive-memory` skill from ClawHub
- Auto-compaction when approaching token limit
- Optional vector index: `openclaw config set memory.vectorIndex true`

## Skills (CORRECTED)

- Install via: `npx openclawskill install <name>` (NOT `openclaw skills install`)
- Marketplace: openclawskill.ai (NOT clawhub.com — that URL redirects elsewhere)
- GitHub org: github.com/openclaw (includes clawhub repo)
- Skills are SKILL.md files — natural language instructions
- Per-agent: `~/.openclaw/workspace-<agent>/skills/`
- Shared: `~/.openclaw/skills/`

## Notion Integration

- NOT a native config-level integration
- Available via skills (e.g., notion-writer skill from ClawHub)
- Or via HTTP requests tool if the agent has web access

## Key Corrections from Original Plan

| Original Claim | Reality |
|---|---|
| Config is YAML (`config.yaml`) | JSON5 (`openclaw.json`) |
| Install via curl script | `npm install -g openclaw@latest` |
| `openclaw skills install` | `npx openclawskill install` |
| ClawHub at clawhub.com | openclawskill.ai |
| Scheduler in config YAML | Cron via CLI (`openclaw cron add`) |
| Model routing by task type | Model per agent (`model.primary`) |
| Notion as native integration | Notion via skill |
| Agent-to-agent always on | Must explicitly enable `tools.agentToAgent` |

## v2026.3.7 Release Highlights

- Context Engine plugin interface (lifecycle hooks for alternative context management)
- ACP persistent channel bindings (survive restarts)
- Telegram topic bindings and per-topic agent routing
- Web search provider selection in onboarding
- Spanish locale support
