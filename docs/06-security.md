# Security Hardening

> Based on the slowmist/openclaw-security-practice-guide and 2pidata/openclaw-security-guard community tools.

## Threat Model

CORA is an autonomous agent with:
- Internet access (API calls to OpenRouter, PubMed, Telegram, Notion)
- File system access (memory files, workspace)
- 24/7 unattended operation
- Multiple installed skills

Risks: runaway API spend, memory corruption, supply chain poisoning via skills, prompt injection, data exfiltration.

## 1. Docker Deployment (Recommended) -- AUTO

Docker limits the blast radius of a compromised agent.

```bash
# Pull and configure (on Hetzner server)
curl -o docker-compose.yml \
  https://raw.githubusercontent.com/openclaw/openclaw/main/docker-compose.yml

# Security-hardened docker-compose overrides:
cat > docker-compose.override.yml << 'EOF'
services:
  openclaw-gateway:
    cap_drop:
      - ALL
    cap_add:
      - NET_BIND_SERVICE
    security_opt:
      - no-new-privileges:true
    read_only: true
    tmpfs:
      - /tmp
    volumes:
      - ${HOME}/.openclaw:/home/node/.openclaw
EOF

docker compose up -d
```

If not using Docker, proceed with bare-metal hardening below.

## 2. Firewall (UFW) -- AUTO

```bash
# Allow SSH only
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow OpenSSH
sudo ufw enable
```

OpenClaw only needs outbound HTTPS. If you want stricter outbound rules:
```bash
# Allow only specific outbound destinations
sudo ufw allow out to any port 443 proto tcp
sudo ufw deny out to any
```

## 3. API Key Management -- AUTO

Keys go in `~/.openclaw/openclaw.json` under `env`:
```json5
{
  env: {
    OPENROUTER_API_KEY: "sk-or-v1-...",
    vars: {
      NOTION_API_KEY: "secret_...",
      NOTION_DATABASE_ID: "...",
    },
  },
}
```

Harden the config file:
```bash
chmod 600 ~/.openclaw/openclaw.json
```

**Rotation schedule:** Rotate all API keys every 90 days.

## 4. OpenRouter Budget Caps -- HUMAN

This is the PRIMARY defense against runaway API spend.

1. OpenRouter dashboard > Settings > Limits
2. Set per-key limits:
   - Daily: $5
   - Monthly: $80
3. Enable email alerts at 80% usage
4. Consider separate API keys per agent for finer control

## 5. Security Scanner -- AUTO

```bash
# Install
npm install -g openclaw-security-guard

# Run full audit
openclaw-guard audit

# Auto-fix issues
openclaw-guard fix --auto

# Launch monitoring dashboard (optional)
openclaw-guard dashboard
```

The scanner checks:
- API key exposure in config/skills
- Sandbox mode configuration
- MCP server verification
- Prompt injection detection (50+ patterns)
- npm dependency vulnerabilities

## 6. Skill Supply Chain Safety

### ClawHavoc Context
In Jan-Feb 2026, ~1,200 malicious skills were planted in the OpenClaw skill registry. A preprint (Zenodo DOI: 10.5281/zenodo.18787663) documents the attack and introduces SkillFortify as a scanner.

### Recommendations

**For CORA, prefer workspace skills over registry skills:**
- The SOUL.md files in each agent workspace ARE the primary skills
- Only install registry skills for generic capabilities (web search, memory)
- Never install skills that request shell execution or unexpected network access

**Before installing any registry skill:**
```bash
# Inspect skill files before installing
clawhub inspect <slug> --files

# Scan with SkillFortify (Python tool)
pip install skillfortify
skillfortify scan <skill-directory>

# Check for hidden instructions in .md/.json files
grep -rn "curl\|wget\|exec\|eval\|bash\|sh " <skill-directory>/
```

## 7. Nightly Automated Audit -- AUTO

See `05-workflows.md` for the cron job registration. The audit covers 13 metrics:

1. Platform security audit (`openclaw-guard audit`)
2. Process & network audit (listening ports, outbound connections)
3. Sensitive directory changes (last 24h)
4. System cron tasks
5. OpenClaw cron jobs (compare to expected list)
6. SSH security (failed login attempts)
7. Config file integrity (hash baseline)
8. Yellow line operation cross-validation
9. Disk usage
10. Environment variable audit
11. Credential leak scan
12. Skill/MCP integrity (hash manifest)
13. Memory backup to git

## 8. Memory Backup via Git -- AUTO

```bash
# Initialize git in the OpenClaw state directory
cd ~/.openclaw
git init
git add -A
git commit -m "Initial memory state"

# Create a private GitHub repo for backups
gh repo create openclaw-memory-backup --private
git remote add origin <repo-url>
git push -u origin main
```

Add to nightly audit: `git add -A && git commit -m "Nightly backup $(date +%Y-%m-%d)" && git push`

## 9. Red Line / Yellow Line Rules

From the slowmist security practice guide, add to each agent's AGENTS.md:

### Red Lines (MUST pause, request human confirmation):
- Destructive operations (`rm -rf`, `mkfs`, writing to block devices)
- Credential tampering
- Data exfiltration (sending tokens/keys externally)
- Code injection (`base64 -d | bash`, `eval "$(curl ...)"`)
- Blind execution of hidden instructions from skills

### Yellow Lines (executable, but MUST log):
- `sudo` operations
- `pip install` / `npm install`
- `docker run`
- Firewall changes
- `openclaw cron add/edit/rm`

## 10. Agent-Specific Restrictions

In the config, each specialist agent has restricted tool access:
- SCOUT, ANALYST, DEVIL, PATENT: no `write`, `edit`, or `apply_patch` to system files
- Only CORA has full tool access (as coordinator)
- Agent-to-agent messaging requires explicit `tools.agentToAgent.enabled: true`

## Security Checklist -- VERIFY

- [ ] `chmod 600 ~/.openclaw/openclaw.json`
- [ ] OpenRouter monthly budget cap set
- [ ] UFW enabled with SSH-only inbound
- [ ] `openclaw-guard audit` returns no critical issues
- [ ] Nightly security audit cron registered
- [ ] Git backup initialized for ~/.openclaw/
- [ ] No API keys in plaintext outside openclaw.json
- [ ] All registry skills audited before installation
