# OpenClaw Installation & Configuration

## Step 1: Install OpenClaw -- AUTO

```bash
# CORRECT install method (NOT curl script)
npm install -g openclaw@latest

# Verify
openclaw --version
# Expected: 2026.3.x
```

## Step 2: Run Onboarding Wizard -- AUTO (with HUMAN input)

```bash
openclaw onboard --install-daemon
```

The wizard will ask for:
1. **LLM provider**: Select "OpenRouter" and paste your OpenRouter API key
2. **Gateway token**: Generates a secure token for the dashboard -- save it
3. **Daemon install**: Say yes -- creates systemd user service

## Step 3: Verify Service -- VERIFY

```bash
# Check service is running
systemctl --user status openclaw

# Tail logs
journalctl --user -u openclaw -f

# Check health endpoint
curl -s http://127.0.0.1:18789/healthz
```

## Step 4: Deploy Configuration -- AUTO

Copy `config/openclaw.json` from this repo to `~/.openclaw/openclaw.json`:

```bash
# Back up the default config first
cp ~/.openclaw/openclaw.json ~/.openclaw/openclaw.json.bak

# Deploy the CORA config
cp config/openclaw.json ~/.openclaw/openclaw.json
```

**IMPORTANT:** Before deploying, edit the config to replace all `REPLACE_ME` placeholders:
- `OPENROUTER_API_KEY`: Your OpenRouter API key
- `TELEGRAM_BOT_TOKEN`: Your Telegram bot token (see 04-integrations.md)
- `TELEGRAM_USER_ID`: Your Telegram numeric user ID

OpenClaw watches the config file and hot-reloads on changes.

## Step 5: Create Agent Workspaces -- AUTO

```bash
# Create workspace directories for all 6 agents
mkdir -p ~/.openclaw/workspace-cora
mkdir -p ~/.openclaw/workspace-scout-lit
mkdir -p ~/.openclaw/workspace-scout-data
mkdir -p ~/.openclaw/workspace-analyst
mkdir -p ~/.openclaw/workspace-devil
mkdir -p ~/.openclaw/workspace-patent
```

## Step 6: Deploy SOUL.md Files -- AUTO

Copy persona files from this repo into each agent's workspace:

```bash
# CORA (coordinator + PI)
cp agents/cora-soul.md ~/.openclaw/workspace-cora/SOUL.md

# SCOUT-LIT (literature surveillance)
cp agents/scout-lit-soul.md ~/.openclaw/workspace-scout-lit/SOUL.md

# SCOUT-DATA (structured database queries)
cp agents/scout-data-soul.md ~/.openclaw/workspace-scout-data/SOUL.md

# ANALYST (data extraction)
cp agents/analyst-soul.md ~/.openclaw/workspace-analyst/SOUL.md

# DEVIL (falsification)
cp agents/devil-soul.md ~/.openclaw/workspace-devil/SOUL.md

# PATENT (competitive intelligence)
cp agents/patent-soul.md ~/.openclaw/workspace-patent/SOUL.md
```

## Step 7: Deploy Initial Memory Files -- AUTO

```bash
# Create CORA's initial memory structure
cat > ~/.openclaw/workspace-cora/MEMORY.md << 'EOF'
# CORA Memory

## Active Targets
(none yet -- will populate after first literature scan)

## Search Query Status
Last full scan: never
Query groups rotated: none

## Scoring Framework
Using 9-dimension /45 scoring rubric (see SOUL.md Section 6)

## Self-Education
Last methodology review: never
Next scheduled: first of next month
EOF

# Create target registry
touch ~/.openclaw/workspace-cora/target-registry.md
touch ~/.openclaw/workspace-cora/processed-papers.md

# Create SCOUT-LIT memory structure
cat > ~/.openclaw/workspace-scout-lit/MEMORY.md << 'EOF'
# SCOUT-LIT Memory

## Query Rotation Status
Last full rotation: never
Groups completed this cycle: none

## Processing Stats
Total papers scanned: 0
Total papers flagged (>= 6): 0
EOF

touch ~/.openclaw/workspace-scout-lit/processed-papers.md
touch ~/.openclaw/workspace-scout-lit/query-rotation-log.md

# Create SCOUT-DATA memory structure
cat > ~/.openclaw/workspace-scout-data/MEMORY.md << 'EOF'
# SCOUT-DATA Memory

## Last Query Run
No queries run yet.
EOF
```

## Step 8: Install Skills -- AUTO (with caution)

```bash
# Install core skills (verify each before installing)
# NOTE: Use npx openclawskill, NOT openclaw skills install

# Memory system (FSRS-6 spaced repetition)
npx openclawskill install cognitive-memory

# Soul personality system
npx openclawskill install soul-personality

# Web search capability
npx openclawskill install web-search
```

**Security warning:** Before installing any skill from the registry:
1. Check download count (prefer > 1,000 installs)
2. Read the SKILL.md source: `clawhub inspect <slug> --files`
3. Scan for hidden instructions in .md and .json files
4. Consider writing custom workspace skills instead (see agents/ directory)

For CORA's specialized needs, the workspace SOUL.md files ARE the skills. The registered skills above are only for generic capabilities.

## Step 9: Install Security Scanner -- AUTO

```bash
# Install the security guard tool
npm install -g openclaw-security-guard

# Run initial audit
openclaw-guard audit

# Fix any issues found
openclaw-guard fix --auto
```

## Step 10: Verify Multi-Agent Setup -- VERIFY

```bash
# List all agents and their bindings
openclaw agents list --bindings

# Expected output should show all 6 agents:
# - cora (default) -> telegram
# - scout-lit
# - scout-data
# - analyst
# - devil
# - patent

# Check channel status
openclaw channels status --probe

# Restart gateway to pick up all changes
systemctl --user restart openclaw
```

## Step 10.5: Verify Model Assignments -- VERIFY

After deploying config and restarting, verify each agent has the correct model:

```bash
# Check each agent's model from the config
grep -A2 '"id":' ~/.openclaw/openclaw.json | grep -E '"id"|"primary"'
```

Expected model assignments:
- cora: `openrouter/moonshotai/kimi-k2.5`
- scout-lit: `openrouter/google/gemini-2.5-flash`
- scout-data: `openrouter/google/gemini-2.5-flash`
- analyst: `openrouter/minimax/minimax-01`
- devil: `openrouter/moonshotai/kimi-k2.5`
- patent: `openrouter/google/gemini-2.5-flash`

If all agents show the same model, the onboarding wizard may have overwritten assignments. Redeploy `openclaw.json` from this repo and restart.

## Docker Alternative

If you prefer Docker isolation (recommended for production):

```bash
# Clone the official docker-compose
curl -o docker-compose.yml https://raw.githubusercontent.com/openclaw/openclaw/main/docker-compose.yml

# Set environment variables
export OPENCLAW_CONFIG_DIR=~/.openclaw
export OPENCLAW_WORKSPACE_DIR=~/.openclaw/workspace-cora
export OPENCLAW_GATEWAY_TOKEN=<your-token>

# Start
docker compose up -d

# Check health
docker compose ps
curl -s http://127.0.0.1:18789/healthz
```

Note: Docker containers need volume mounts for all 6 agent workspaces. Edit docker-compose.yml to add:
```yaml
volumes:
  - ~/.openclaw:/home/node/.openclaw
  - ~/.openclaw/workspace-cora:/home/node/.openclaw/workspace-cora
  - ~/.openclaw/workspace-scout-lit:/home/node/.openclaw/workspace-scout-lit
  - ~/.openclaw/workspace-scout-data:/home/node/.openclaw/workspace-scout-data
  - ~/.openclaw/workspace-analyst:/home/node/.openclaw/workspace-analyst
  - ~/.openclaw/workspace-devil:/home/node/.openclaw/workspace-devil
  - ~/.openclaw/workspace-patent:/home/node/.openclaw/workspace-patent
```
