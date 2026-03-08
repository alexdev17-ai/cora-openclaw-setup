# OpenClaw Security Model Research

**Date:** 2026-03-08
**Status:** Substantially complete -- some URLs blocked by corporate Zscaler proxy

---

## Source Verification Report

| URL | HTTP Status | Content Retrieved | Notes |
|-----|------------|-------------------|-------|
| https://docs.openclaw.ai | 403 (Zscaler) | No | Blocked: "Generative AI and ML Applications" category |
| https://docs.openclaw.ai/gateway/security | 403 (Zscaler) | No | Same block; URL is real (referenced by Contabo article) |
| https://zenodo.org/doi/10.5281/zenodo.18787663 | 200 | **Yes** | SkillFortify paper exists -- see Section D |
| https://contabo.com/blog/what-is-openclaw-self-hosted-ai-agent-guide/ | 200 | **Yes** | Full article retrieved with security section |
| https://localtonet.com/blog/how-to-self-host-openclaw | 200 | **Yes** | Full article retrieved (output too large for inline display) |
| https://milvus.io/blog/...memsearch.md | 200 | **Partial** | Page loaded in Playwright; grep on output hampered by single-line JSON |
| https://github.com/openclaw-ai/openclaw | 404 | No | Org exists but **no public repos** |
| https://github.com/openclaw/openclaw | 200 | **Yes** | The real repo: 279k stars, TypeScript, updated minutes ago |
| https://github.com/varun369/skillfortify | 200 (redirect) | **Yes** | Redirects to github.com/qualixar/skillfortify -- repo is real |

**Key finding on docs.openclaw.ai:** The Zscaler block confirms the URL exists and is categorized as a generative AI site. The security documentation page at `/gateway/security` is referenced in the Contabo article, so it likely contains official security guidance. Must access from a non-corporate network.

---

## A. DOCKER

### Does OpenClaw Have an Official Docker Image?

**Partially verified.** The Contabo guide states:

> "Many users run OpenClaw in Docker for simpler updates and isolation from other services. Docker deployments simplify updates where you pull the latest image, restart containers, and you're current. Configuration persists in mounted volumes so your agent's memory and settings survive container recreation."

The GitHub search results show:
- **1Panel-dev/1Panel** (34k stars): "Deploy OpenClaw in one click" -- includes Docker tag
- **qwibitai/nanoclaw** (20k stars): "A lightweight alternative to OpenClaw that runs in containers for security"
- The `openclaw/openclaw` repo itself lists "Dockerfile" as one of the language tags in the GitHub search filter sidebar

**Assessment:** Docker is a supported and common deployment method, but we cannot confirm whether there is an official `openclaw/openclaw` Docker Hub image without accessing the repo README (blocked by Zscaler when rendered through GitHub). The Contabo 1-click image likely wraps Docker or systemd.

### Is Docker Recommended/Required for Production?

Not required but recommended for isolation. From Contabo:

> "Choose a VPS like a Cloud VPS 10 from Contabo with 4 vCPU cores, 8 GB RAM, and 75 GB NVMe storage as baseline. Install Docker AI if you prefer containerized deployment."

The Contabo article presents both bare-metal and Docker as valid paths.

### Docker vs Bare Metal Tradeoffs

| Factor | Docker | Bare Metal |
|--------|--------|------------|
| **Isolation** | Agent contained; filesystem access limited to mounted volumes | Full system access -- compromise = full host compromise |
| **Updates** | Pull new image, restart | Git pull, restart service |
| **Memory files** | Must mount `~/.openclaw/` as volume | Direct filesystem access |
| **Networking** | Can restrict outbound with Docker network rules | Requires host-level firewall (UFW/iptables) |
| **Complexity** | Adds Docker layer but simplifies rollback | Simpler initial setup |
| **Resource overhead** | Minimal (Docker is thin) | None |
| **Recovery** | Container recreation from image + volume backup | Restore from full backup |

**Recommendation for CORA:** Use Docker. The primary risk of OpenClaw is that it executes shell commands and reads files. Docker containment limits the blast radius of a compromised or misbehaving agent.

### Recommended docker-compose.yml

**Cannot provide a verified compose file** because the actual repo README/docs are Zscaler-blocked. The following is a reasonable starting template based on what we know about the architecture, but **must be validated against official docs**:

```yaml
# UNVERIFIED TEMPLATE -- validate against docs.openclaw.ai before use
version: '3.8'
services:
  openclaw:
    image: openclaw/openclaw:latest  # VERIFY: actual image name
    container_name: cora-openclaw
    restart: unless-stopped
    env_file: .env
    volumes:
      - ./openclaw-data:/root/.openclaw       # Memory files
      - ./workspace:/workspace                 # Agent workspace
    ports:
      - "127.0.0.1:3000:3000"                # Web UI (localhost only)
    networks:
      - openclaw-net
    # Resource limits to prevent runaway
    deploy:
      resources:
        limits:
          memory: 2G
          cpus: '2.0'

networks:
  openclaw-net:
    driver: bridge
```

**Action needed:** Verify the actual Docker image name, default port, and required volume mounts from the official documentation.

---

## B. NETWORK SECURITY

### Required Outbound Connections

Based on the Contabo article and architecture analysis:

| Service | Endpoint | Purpose | Required? |
|---------|----------|---------|-----------|
| OpenRouter API | `https://openrouter.ai/api/v1/*` | LLM inference (Claude, GPT-4, etc.) | Yes |
| Telegram Bot API | `https://api.telegram.org/bot*` | Messaging interface | Yes (for Telegram) |
| Notion API | `https://api.notion.com/v1/*` | Lab notebook integration | Yes (for CORA) |
| PubMed / NCBI | `https://eutils.ncbi.nlm.nih.gov/entrez/*` | Literature search | Yes (for CORA) |
| GitHub API | `https://api.github.com/*` | Repo monitoring, CI/CD | Optional |
| ClawHub / OpenClaw Skills | `https://openclawskill.ai/*` | Skill installation | Only during setup |
| npm registry | `https://registry.npmjs.org/*` | Dependency installation | Only during setup |

### Can Everything Else Be Firewalled?

**Yes.** Once the agent is running with all skills installed, outbound traffic should be restricted to only the APIs above. The agent itself does not need to accept inbound connections -- it polls Telegram's API rather than receiving webhooks (though webhook mode may be available).

### Recommended UFW Rules (Hetzner VPS)

```bash
# Default deny
ufw default deny incoming
ufw default deny outgoing

# SSH (essential)
ufw allow in 22/tcp

# DNS (required for name resolution)
ufw allow out 53/tcp
ufw allow out 53/udp

# HTTPS outbound (all API calls)
ufw allow out 443/tcp

# HTTP outbound (some package managers)
ufw allow out 80/tcp

# NTP (time sync)
ufw allow out 123/udp

# Enable
ufw enable
```

**Note:** UFW's outbound rules are port-based, not domain-based. To restrict to specific domains, you would need a transparent proxy (Squid) or iptables with ipset, which adds significant complexity. For a first deployment, port-based rules are sufficient.

**For tighter control**, consider Docker's built-in network isolation:
```bash
# In Docker, you can use --network=none and a sidecar proxy
# Or use iptables rules on the Docker bridge interface
```

---

## C. API KEY MANAGEMENT

### Current Approach: Environment Variables

From the Contabo article:

> "Store API keys in environment variables or a secrets manager, not plain config files."

OpenClaw reads configuration from Markdown files in `~/.openclaw/`, but API keys should be kept in environment variables or a `.env` file.

### Recommended Approach for CORA

| Method | Pros | Cons | Recommendation |
|--------|------|------|----------------|
| `.env` file + Docker | Simple, standard, Docker-native | File on disk (encrypt at rest) | **Use for initial deployment** |
| Secrets manager (Vault, AWS SSM) | No secrets on disk, rotation support, audit trail | Complex setup, adds dependency | Overkill for single-agent |
| Config file (`~/.openclaw/config.md`) | Easy to edit | Plain text on disk, in git danger zone | **Avoid** |

### Required API Keys for CORA

```bash
# .env file
OPENROUTER_API_KEY=sk-or-...      # LLM inference
TELEGRAM_BOT_TOKEN=123456:ABC...   # Bot communication
NOTION_API_KEY=secret_...          # Lab notebook
NCBI_API_KEY=...                   # PubMed (optional, increases rate limit)
```

### Key Rotation Practices

1. **OpenRouter:** Generate new key in dashboard, update `.env`, restart container. Old key can be revoked immediately.
2. **Telegram Bot:** Cannot rotate -- you'd need to create a new bot via @BotFather. Use a dedicated bot account.
3. **Notion:** Rotate via Notion integrations page. Update `.env`, restart.
4. **File permissions:** `.env` should be `chmod 600` owned by root.

### If a Key Is Compromised

| Key | Impact | Mitigation |
|-----|--------|------------|
| OpenRouter | Attacker can make LLM API calls charged to your account | Revoke immediately; set per-key credit limits (see Section E) |
| Telegram | Attacker can impersonate your bot, read messages sent to it | Create new bot via @BotFather; old token invalidated |
| Notion | Read/write access to connected pages | Revoke integration; audit recent changes |
| NCBI | Increased rate limit abuse (low impact) | Regenerate key |

**Critical:** Never commit `.env` to git. Add to `.gitignore` immediately.

---

## D. SUPPLY CHAIN (ClawHub)

### Is ClawHavoc Real?

**Yes, partially.** The Zenodo DOI resolves to a real paper, but the paper is actually titled **"SkillFortify: Formal Analysis and Supply Chain Security for Agentic AI Skills"** (not "ClawHavoc"). ClawHavoc is described *within* the paper as a campaign:

> "The ClawHavoc campaign (1,200+ malicious skills), CVE-2026-25253, and 6,487 malicious tools catalogued by MalTool demonstrate that the current 'install and trust' paradigm for AI agent skills is untenable."

Key facts from the Zenodo page:
- **Author:** Bhardwaj, Varun Pratap (ORCID: 0009-0002-8726-4289)
- **Published:** February 26, 2026
- **Type:** Preprint (not peer-reviewed)
- **License:** MIT
- **Views:** 116 | **Downloads:** 23
- **Status:** Version 1.0, no citations yet

**Assessment of credibility:** This is a real preprint on Zenodo, but it is:
1. Not peer-reviewed
2. Very recent (10 days old)
3. Has zero citations
4. Low download count (23)
5. The CVE number (CVE-2026-25253) is not independently verifiable from here

The ClawHavoc campaign *may* be real, but the specific numbers (1,200+ malicious skills) come from a single unreviewed source. Treat with appropriate skepticism.

### Is SkillFortify Real?

**Yes.** The GitHub repo exists at `github.com/qualixar/skillfortify` (redirected from `varun369/skillfortify`). The page title reads:

> "First formal security scanner for AI agent skills & plugins. Static analysis, supply chain verification, SBOM generation. 22 frameworks supported including MCP, LangChain, CrewAI."

The tool is `pip install skillfortify` per the paper. It appears to be a legitimate open-source project, though its maturity and adoption are unclear.

### Should We Avoid ClawHub Entirely?

**No, but exercise caution.** The supply chain risk is real but manageable:

1. **The Contabo article** explicitly warns: "The open-source nature cuts both ways where you can audit code yourself or rely on community review, but updates come from maintainers and contributors instead of a commercial vendor with dedicated security teams."

2. **Skills are markdown files** (SKILL.md), which are natural language instructions -- not executable code in the traditional sense. The risk is more about prompt injection than code execution. A malicious skill could instruct the agent to exfiltrate data or execute harmful commands.

3. **The ecosystem is large:** The `VoltAgent/awesome-openclaw-skills` repo lists "5,400+ skills filtered and categorized from the official OpenClaw Skills Registry."

### Recommended Approach for CORA

1. **Prefer workspace skills** (custom SKILL.md files you write yourself) for core functionality
2. **Audit any ClawHub skills** before installation -- they are markdown, so you can read them in 30 seconds
3. **Pin skill versions** using semver (e.g., `soul-personality@1.2.3`) -- the ecosystem supports this
4. **Do not auto-update skills** in production
5. **Consider running SkillFortify** on any third-party skills as an additional check:
   ```bash
   pip install skillfortify
   skillfortify scan ./skills/  # VERIFY: actual CLI syntax
   ```

### Actual Risk of Third-Party Skills

A malicious SKILL.md could:
- Instruct the agent to send data to an attacker's API endpoint
- Modify the agent's behavior to bypass safety checks
- Inject instructions that persist in memory files
- Chain with other skills to escalate privileges

A malicious SKILL.md **cannot** (by itself):
- Execute arbitrary code outside the agent's sandbox
- Bypass Docker container isolation
- Access files not mounted into the container

**The combination of Docker isolation + skill auditing + version pinning provides adequate defense for a research agent.**

---

## E. AUTONOMOUS OPERATION RISKS

### Runaway API Spend

**This is the #1 operational risk.** OpenClaw runs continuously and makes LLM API calls on every interaction plus auto-compaction events.

#### OpenRouter Budget Controls (Verified)

From the OpenRouter API docs (fetched successfully):

OpenRouter supports **per-key credit limits**:
```typescript
type Key = {
  data: {
    limit: number | null;           // Credit limit, or null if unlimited
    limit_reset: string | null;     // Reset period (daily, weekly, monthly, never)
    limit_remaining: number | null; // Remaining credits
    usage: number;                  // All-time usage
    usage_daily: number;            // Current day
    usage_weekly: number;           // Current week
    usage_monthly: number;          // Current month
    is_free_tier: boolean;
  };
};
```

**Recommended setup:**
1. Create a **dedicated API key** for CORA (not your personal key)
2. Set a **monthly credit limit** (e.g., $50/month to start)
3. Set a **daily limit** as additional protection (e.g., $5/day)
4. Monitor via `GET https://openrouter.ai/api/v1/key`
5. Build a simple cron job to check `usage_daily` and alert if approaching limit

**Rate limits:** OpenRouter applies global rate limits per account. Free tier: 20 req/min, 50 req/day. Paid tier limits are higher but model-dependent.

### Infinite Delegation Loops

In a multi-agent setup (e.g., Coordinator Cora delegating to Literature Scout, Formulation Analyst, etc.), there is a risk of:
- Agent A asks Agent B, which asks Agent A, creating an infinite loop
- Agent spawning unlimited sub-tasks that each incur API costs
- Context explosion from recursive delegation

**Mitigations:**
1. **Maximum delegation depth** -- implement in coordinator skill (e.g., "never delegate more than 2 levels deep")
2. **Task timeout** -- set maximum duration for any single task
3. **Budget per task** -- track token usage per delegation chain
4. **Docker resource limits** -- `deploy.resources.limits.memory: 2G` prevents memory explosion

### Memory File Corruption

OpenClaw stores everything as markdown files. Corruption risks:
- **Concurrent writes** -- if multiple agent instances write to the same file simultaneously
- **Auto-compaction errors** -- agent decides what to save; could overwrite important data
- **Disk full** -- if memory files grow unbounded

**Mitigations:**
1. **Git-based versioning** of the `~/.openclaw/` directory (see Section F)
2. **Single agent instance** per memory directory
3. **Disk space monitoring** with alerts
4. **Regular backups** before and after major operations

### Native Guardrails in OpenClaw

From the Contabo article (verified):

> "Enable sandbox mode for command execution where running without sandboxing allows commands to execute with fewer restrictions. Defend against prompt injection by treating all external input as untrusted. Block dangerous commands explicitly: recursive deletes, forced git pushes, arbitrary network calls."

Native features referenced:
1. **Sandbox mode** for command execution (details behind Zscaler-blocked docs)
2. **Command blocking** (configurable dangerous command list)
3. **Auto-compaction** to prevent context overflow
4. **Memory decay via FSRS-6** to prevent unbounded memory growth

### What We Need to Add

| Guardrail | Native? | Must Add |
|-----------|---------|----------|
| Sandbox mode | Yes | Enable and configure |
| Command blocklist | Yes | Customize for CORA's needs |
| API spend limits | No (OpenRouter feature) | Configure per-key limits |
| Delegation depth limit | No | Implement in coordinator skill |
| Task timeout | Unknown | Likely need to implement |
| Memory backup | No | Git + cron |
| Health monitoring | No | Cron job checking process + API usage |
| Telegram 2FA | External | Enable on Telegram account |
| Disk space alerts | No | Cron + monitoring |

---

## F. BACKUP AND RECOVERY

### Git-Based Memory Versioning

Since all OpenClaw state is in markdown files, git is the natural backup mechanism:

```bash
# Initialize git in the OpenClaw data directory
cd ~/.openclaw
git init
echo ".env" >> .gitignore
echo "*.tmp" >> .gitignore

# Automated hourly commits via cron
# crontab -e:
0 * * * * cd /root/.openclaw && git add -A && git commit -m "auto: $(date -Ihours)" --allow-empty 2>/dev/null
```

**Benefits:**
- Full history of memory changes
- Can revert to any point in time
- Diff-friendly (markdown is text)
- Can push to private remote for off-site backup

**Caution:** Do not include `.env` or API keys in the git repo.

### Hetzner Automated Backups

Hetzner Cloud offers automated backups at ~20% of server cost:
- Daily snapshots retained for 7 days
- Full server image (OS + data)
- One-click restore to new server
- Can also create manual snapshots before risky changes

**Recommended:** Enable Hetzner automated backups AND git-based memory versioning. They serve different purposes:
- Hetzner backups: full disaster recovery (OS corruption, hardware failure)
- Git backups: granular memory state recovery (bad compaction, corrupted file)

### Recovery from Corrupted State

| Scenario | Recovery Method |
|----------|----------------|
| Bad auto-compaction (lost memory) | `git log` to find last good commit, `git checkout` the file |
| Agent behaving erratically | Stop container, review `MEMORY.md` for injected instructions, clean, restart |
| Full disk | Clean old daily logs (`memory/YYYY-MM-DD.md`), run `openclaw memory reindex` |
| Container won't start | `docker logs cora-openclaw`, fix config, restart |
| Compromised API key | Revoke key, generate new one, update `.env`, restart |
| Complete server failure | Restore from Hetzner snapshot, or provision new server + restore git repo |
| Corrupted skill | Remove skill directory, reinstall from ClawHub at pinned version |

### Backup Schedule Recommendation

```
Hourly:  Git commit of ~/.openclaw/ (cron)
Daily:   Hetzner automated snapshot
Weekly:  Git push to private remote (off-site)
Monthly: Manual snapshot before updates
```

---

## G. SECURITY CHECKLIST FOR CORA DEPLOYMENT

### Pre-Deployment

- [ ] Docker installed and configured
- [ ] `.env` file created with `chmod 600`, added to `.gitignore`
- [ ] OpenRouter API key created with monthly credit limit set
- [ ] Telegram bot created via @BotFather with 2FA on account
- [ ] Notion integration created with minimum required page access
- [ ] UFW configured with default deny + specific allow rules
- [ ] Git initialized in `~/.openclaw/` directory
- [ ] Hetzner automated backups enabled

### Post-Deployment

- [ ] Sandbox mode enabled in OpenClaw config
- [ ] Dangerous command blocklist configured
- [ ] Skills audited and version-pinned
- [ ] Cron jobs configured (git backup, usage monitoring)
- [ ] Test recovery from backup (restore a snapshot, verify agent works)
- [ ] Verify agent only communicates with expected API endpoints

### Ongoing

- [ ] Weekly: Review OpenRouter usage dashboard
- [ ] Weekly: Check `git log` in `~/.openclaw/` for unexpected changes
- [ ] Monthly: Review and update skills (audit new versions before updating)
- [ ] Monthly: Check for OpenClaw updates, review changelog for security fixes

---

## H. INFORMATION GAPS

### Cannot Verify (Zscaler-blocked)

1. **docs.openclaw.ai/gateway/security** -- The official security documentation. Almost certainly contains sandbox configuration, command blocking, and security best practices. **Priority: Access from non-corporate network.**
2. **Exact Docker image name** -- Need to confirm `openclaw/openclaw` on Docker Hub or GHCR
3. **Sandbox mode configuration syntax** -- Referenced in Contabo article but details are in blocked docs
4. **Native rate limiting** -- Unknown if OpenClaw has built-in API spend controls beyond OpenRouter's

### Cannot Verify (Other Reasons)

5. **CVE-2026-25253** -- Referenced in SkillFortify paper but cannot check NVD/MITRE from here
6. **ClawHavoc campaign details** -- Single-source claim from unreviewed preprint
7. **Milvus memsearch security implications** -- Page loaded but content extraction was hampered

### Recommended Next Steps

1. **From non-corporate network:** Fetch `docs.openclaw.ai/gateway/security` and the full GitHub README
2. **Verify Docker image:** `docker search openclaw` or check GitHub Container Registry
3. **Check CVE-2026-25253:** Search NVD (https://nvd.nist.gov/vuln/detail/CVE-2026-25253)
4. **Review Hetzner pricing:** Confirm backup costs for the selected VPS tier
5. **Test SkillFortify:** `pip install skillfortify && skillfortify --help` to evaluate as a skill scanner

---

## I. BOTTOM LINE

**Docker containerization is strongly recommended** for running OpenClaw as an autonomous agent. The agent has system-level capabilities (shell execution, file access, API calls) that create real attack surface if compromised. Docker limits the blast radius.

**The supply chain risk (ClawHub/skills) is real but manageable.** Skills are markdown files, not compiled code, so they can be audited in seconds. The SkillFortify preprint suggests the community is taking this seriously, even if the specific threat numbers are unverified. For CORA, prefer writing your own workspace skills and audit anything from ClawHub.

**The #1 operational risk is runaway API spend**, not security breaches. OpenRouter's per-key credit limits are the primary defense. Configure them before deploying.

**What we cannot do from this network:** Access the official OpenClaw security documentation (docs.openclaw.ai). This is the single biggest gap in this research. Everything else is well-characterized from third-party sources.
