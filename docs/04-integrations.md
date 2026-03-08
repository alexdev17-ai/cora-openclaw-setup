# Integrations Setup

## 1. OpenRouter API -- HUMAN

1. Go to `openrouter.ai` > API Keys > Create new key
2. Name it: `cora-hetzner`
3. **Set a monthly credit limit** (e.g., $80/month) to prevent runaway spend
4. Copy the key (starts with `sk-or-v1-...`)
5. Add to config: edit `~/.openclaw/openclaw.json`, set `env.OPENROUTER_API_KEY`

### Cost Controls -- VERIFY

After setting up, verify budget limits:
- OpenRouter dashboard > Settings > Limits
- Set daily limit: $5
- Set monthly limit: $80
- Enable email alerts at 80% usage

## 2. Telegram Bot -- HUMAN

### Step 1: Create Bot

1. Open Telegram, search for `@BotFather`
2. Send `/newbot`
3. Name: `CORA Research Agent`
4. Username: `cora_crc_bot` (must end in `_bot`)
5. Copy the bot token (format: `7123456789:AAFxxx...`)

### Step 2: Get Your User ID

1. Message `@userinfobot` on Telegram
2. Copy your numeric user ID (e.g., `123456789`)

### Step 3: Add to Config -- AUTO

Edit `~/.openclaw/openclaw.json`:
```json5
{
  channels: {
    telegram: {
      enabled: true,
      botToken: "YOUR_BOT_TOKEN_HERE",
      dmPolicy: "allowlist",
      allowFrom: ["tg:YOUR_USER_ID"],
    },
  },
}
```

### Step 4: Pair -- VERIFY

```bash
# Restart gateway to pick up Telegram config
systemctl --user restart openclaw

# From Telegram, message your bot: /start
# CORA should reply (if dmPolicy is "pairing", you'll get a code)

# Verify from server:
openclaw channels status --probe
```

## 3. Notion -- HUMAN

Notion integration is via a workspace skill, not native config.

### Step 1: Create Integration

1. Go to `notion.so/my-integrations`
2. Create new: "CORA Research Agent"
3. Capabilities: Read content, Update content, Insert content
4. Copy Internal Integration Token (`secret_xxx...`)

### Step 2: Create Target Dossier Database

Create a Notion database: "CRC Target Registry" with these properties:

| Property | Type |
|----------|------|
| Target Name | Title |
| Aliases | Text |
| CORA Score | Number (/45) |
| Evidence Level | Select (red/yellow/green) |
| CRC Subtype | Multi-select (MSI, MSS, KRAS-mut, BRAF-mut, CMS1-4) |
| Study Count | Number |
| First Flagged | Date |
| Dossier Date | Date |
| Status | Select (In Review, Ready, Deprioritised, Watching) |
| Lead DOI | URL |

Share the database with your CORA integration.

### Step 3: Add Notion Skill to CORA Workspace -- AUTO

Create a custom workspace skill (safer than installing from registry):

```bash
mkdir -p ~/.openclaw/workspace-cora/skills/notion-writer
cat > ~/.openclaw/workspace-cora/skills/notion-writer/SKILL.md << 'SKILL_EOF'
# Notion Writer Skill

When asked to write a dossier to Notion, use the Notion API:

## Configuration
- API Key: stored in env var NOTION_API_KEY
- Database ID: stored in env var NOTION_DATABASE_ID

## Usage
Use HTTP requests to the Notion API (api.notion.com/v1) with:
- Authorization: Bearer ${NOTION_API_KEY}
- Notion-Version: 2022-06-28
- Content-Type: application/json

## Create Page
POST /v1/pages with parent database_id and properties matching the schema.
SKILL_EOF
```

### Step 4: Set Environment Variables -- AUTO

Add to `~/.openclaw/openclaw.json` under `env.vars`:
```json5
{
  env: {
    vars: {
      NOTION_API_KEY: "secret_xxx...",
      NOTION_DATABASE_ID: "your-database-id",
    },
  },
}
```

## 4. PubMed E-utilities -- AUTO (optional API key)

PubMed allows unauthenticated access at 3 requests/second. For higher throughput (10 req/s), register for an API key:

1. Go to `ncbi.nlm.nih.gov/account/` and register -- HUMAN
2. Request API key from NCBI Settings
3. Add to env vars in openclaw.json

Without an API key, CORA will still work but at lower throughput. For the planned ~700 abstracts/week, unauthenticated access is sufficient.

## 5. Semantic Scholar API -- AUTO (optional)

Free tier allows 100 requests/minute without authentication. For CORA's volume, this is sufficient. No setup needed.

If you need higher limits, register at `semanticscholar.org/product/api` for an API key.
