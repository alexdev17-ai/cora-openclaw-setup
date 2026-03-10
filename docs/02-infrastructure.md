# Infrastructure Setup

> You already have a Hetzner account. This guide is short and focused on getting the server ready for OpenClaw.

## Server Specification

| Setting | Value |
|---------|-------|
| Instance | CX32 (Shared AMD) |
| vCPU | 4 |
| RAM | 8 GB |
| Storage | 80 GB SSD |
| OS | Ubuntu 24.04 |
| Location | Falkenstein (FSN1) or Nuremberg (NBG1) |
| Backups | Enable automated backups (+20% cost) |

## Step-by-Step

### Step 1: Provision Server -- HUMAN

1. Hetzner Cloud Console > Create Project: `openclaw-cora`
2. Add Server:
   - Location: Falkenstein
   - Image: Ubuntu 24.04
   - Type: CX32
   - SSH Keys: add your public key
   - Firewall: allow SSH (22) inbound, block all else
   - Name: `cora-01`
3. Enable backups: yes
4. Note the server IP address

### Step 2: Initial SSH -- HUMAN

```bash
ssh root@<SERVER_IP>
```

### Step 3: Server Hardening -- AUTO

The executing Claude instance can run these commands:

```bash
# Update system
apt update && apt upgrade -y
apt install -y curl git ufw fail2ban unattended-upgrades

# Create dedicated user (never run OpenClaw as root)
useradd -m -s /bin/bash cora
usermod -aG sudo cora
cp -r ~/.ssh /home/cora/
chown -R cora:cora /home/cora/.ssh

# Firewall
ufw allow OpenSSH
ufw enable

# Switch to cora user for all subsequent steps
su - cora
```

### Step 4: Install Node.js 22 -- AUTO

```bash
# Install nvm
curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
source ~/.bashrc

# Install Node 22 LTS
nvm install 22
nvm use 22
nvm alias default 22
```

### Step 5: Verify -- VERIFY

```bash
node --version
# Expected: v22.x.x

npm --version
# Expected: 10.x.x or higher
```

## What Happens Next

After Node.js is installed, proceed to [03-openclaw-install.md](03-openclaw-install.md) for OpenClaw installation.

## Firewall Notes

OpenClaw needs outbound HTTPS to:
- OpenRouter API (openrouter.ai)
- Telegram API (api.telegram.org)
- PubMed E-utilities (eutils.ncbi.nlm.nih.gov)
- Semantic Scholar API (api.semanticscholar.org)
- ClinicalTrials.gov (clinicaltrials.gov) — ClinicalTrials.gov API v2
- bioRxiv/medRxiv (api.biorxiv.org / api.medrxiv.org) — preprints
- OpenAlex (api.openalex.org) — academic graph
- Notion API (api.notion.com)

Ubuntu's default UFW allows all outbound traffic. If you want to restrict outbound, allowlist only these endpoints.

## SSH Access for Executing Claude

The executing Claude instance needs SSH access to run AUTO steps. Provide it with:
1. Server IP address
2. SSH key or password for the `cora` user
3. Confirm `cora` has sudo access
