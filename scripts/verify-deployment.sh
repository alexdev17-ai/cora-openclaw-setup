#!/usr/bin/env bash
# CORA Deployment Verification Script
# Run on the Hetzner server after deploying config, SOULs, and cron jobs.
# Usage: bash scripts/verify-deployment.sh

set -uo pipefail

# Require bash 4+ for associative arrays
if ((BASH_VERSINFO[0] < 4)); then
  echo "ERROR: This script requires bash 4+ (associative arrays). Found: $BASH_VERSION"
  echo "On macOS, install modern bash: brew install bash"
  exit 1
fi

PASS="\033[32mPASS\033[0m"
FAIL="\033[31mFAIL\033[0m"
WARN="\033[33mWARN\033[0m"
BOLD="\033[1m"
RESET="\033[0m"

ERRORS=0
WARNS=0

pass() { echo -e "  [$PASS] $1"; }
fail() { echo -e "  [$FAIL] $1"; ERRORS=$((ERRORS + 1)); }
warn() { echo -e "  [$WARN] $1"; WARNS=$((WARNS + 1)); }

echo -e "${BOLD}=== CORA Deployment Verification ===${RESET}"
echo ""

# ─── CHECK 1: Agent Count ───
echo -e "${BOLD}CHECK 1: Agent Count${RESET}"
AGENT_COUNT=$(openclaw agents list 2>/dev/null | grep -c "^  " || echo "0")
if [ "$AGENT_COUNT" -ge 6 ]; then
  pass "Found $AGENT_COUNT agents (expected >= 6)"
else
  fail "Found $AGENT_COUNT agents (expected >= 6)"
fi

EXPECTED_AGENTS=("cora" "scout-lit" "scout-data" "analyst" "devil" "patent")
for AGENT in "${EXPECTED_AGENTS[@]}"; do
  if openclaw agents list 2>/dev/null | grep -q "$AGENT"; then
    pass "Agent '$AGENT' exists"
  else
    fail "Agent '$AGENT' NOT FOUND — check openclaw.json agents.list"
  fi
done
echo ""

# ─── CHECK 2: Model Assignments ───
echo -e "${BOLD}CHECK 2: Model Assignments${RESET}"
CONFIG="$HOME/.openclaw/openclaw.json"
if [ ! -f "$CONFIG" ]; then
  fail "Config not found at $CONFIG"
else
  declare -A EXPECTED_MODELS=(
    ["cora"]="kimi-k2.5"
    ["scout-lit"]="gemini-2.5-flash"
    ["scout-data"]="gemini-2.5-flash"
    ["analyst"]="gemini-2.5-pro"
    ["devil"]="kimi-k2.5"
    ["patent"]="gemini-2.5-flash"
  )
  for AGENT in "${!EXPECTED_MODELS[@]}"; do
    EXPECTED="${EXPECTED_MODELS[$AGENT]}"
    # Extract model for this agent from JSON config
    ACTUAL=$(python3 -c "
import json
with open('$CONFIG') as f:
    cfg = json.load(f)
for a in cfg.get('agents',{}).get('list',[]):
    if a.get('id') == '$AGENT':
        print(a.get('model',{}).get('primary','NOT_SET'))
        break
" 2>/dev/null || echo "PARSE_ERROR")
    if echo "$ACTUAL" | grep -q "$EXPECTED"; then
      pass "$AGENT: $ACTUAL"
    else
      fail "$AGENT: expected *$EXPECTED*, got '$ACTUAL'"
    fi
  done
fi
echo ""

# ─── CHECK 3: Workspace Existence ───
echo -e "${BOLD}CHECK 3: Workspace Existence${RESET}"
for AGENT in cora scout-lit scout-data analyst devil patent; do
  WS="$HOME/.openclaw/workspace-$AGENT"
  if [ -d "$WS" ]; then
    pass "Workspace $WS exists"
  else
    fail "Workspace $WS NOT FOUND — run: mkdir -p $WS"
  fi
done
echo ""

# ─── CHECK 4: SOUL Files ───
echo -e "${BOLD}CHECK 4: SOUL Files${RESET}"
for AGENT in cora scout-lit scout-data analyst devil patent; do
  SOUL="$HOME/.openclaw/workspace-$AGENT/SOUL.md"
  if [ -f "$SOUL" ]; then
    LINES=$(wc -l < "$SOUL")
    pass "SOUL.md in workspace-$AGENT ($LINES lines)"
  else
    fail "SOUL.md MISSING in workspace-$AGENT"
  fi
done
echo ""

# ─── CHECK 5: API Connectivity ───
echo -e "${BOLD}CHECK 5: API Connectivity (19 curl-testable endpoints)${RESET}"
echo "  (Google Scholar and Google Search use web_search tool — not testable via curl)"

# Dynamic dates for bioRxiv/medRxiv (last 7 days)
END_DATE=$(date +%Y-%m-%d)
START_DATE=$(date -d "-7 days" +%Y-%m-%d 2>/dev/null || date -v-7d +%Y-%m-%d 2>/dev/null || echo "2026-03-01")
declare -A ENDPOINTS=(
  ["PubMed"]="https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pubmed&term=colorectal+cancer&retmode=json&retmax=1"
  ["Europe PMC"]="https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=colorectal+cancer&format=json&pageSize=1"
  ["Semantic Scholar"]="https://api.semanticscholar.org/graph/v1/paper/search?query=colorectal+cancer&limit=1"
  ["GTEx"]="https://gtexportal.org/api/v2/reference/geneSearch?geneId=KRAS&gencodeVersion=v39"
  ["PubChem"]="https://pubchem.ncbi.nlm.nih.gov/rest/pug/gene/geneid/3845/concise/JSON"
  ["NCBI Gene"]="https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esummary.fcgi?db=gene&id=3845&retmode=json"
  ["ClinVar"]="https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=clinvar&term=KRAS&retmode=json&retmax=1"
  ["ChEMBL"]="https://www.ebi.ac.uk/chembl/api/data/target/search.json?q=KRAS&limit=1"
  ["UniProt"]="https://rest.uniprot.org/uniprotkb/search?query=gene_exact:KRAS+AND+organism_id:9606+AND+reviewed:true&format=json&size=1"
  ["GDC/TCGA"]="https://api.gdc.cancer.gov/projects?filters=%7B%22op%22%3A%22%3D%22%2C%22content%22%3A%7B%22field%22%3A%22project_id%22%2C%22value%22%3A%22TCGA-COAD%22%7D%7D&size=1"
  ["DepMap"]="https://depmap.org/portal/api/v2/depmap_model?limit=1"
  ["cBioPortal"]="https://www.cbioportal.org/api/cancer-types?pageSize=1"
  ["Open Targets"]="https://api.platform.opentargets.org/api/v4/graphql POST"
  ["HPA"]="https://www.proteinatlas.org/ENSG00000133703.json"
  ["STRING"]="https://string-db.org/api/json/interaction_partners?identifiers=KRAS&species=9606&limit=1"
  ["ClinicalTrials.gov"]="https://clinicaltrials.gov/api/v2/studies?query.cond=colorectal+cancer&pageSize=1&format=json"
  ["bioRxiv"]="https://api.biorxiv.org/details/biorxiv/${START_DATE}/${END_DATE}/0/1"
  ["medRxiv"]="https://api.medrxiv.org/details/medrxiv/${START_DATE}/${END_DATE}/0/1"
  ["OpenAlex"]="https://api.openalex.org/works?search=colorectal+cancer&per_page=1"
)

for NAME in "${!ENDPOINTS[@]}"; do
  ENTRY="${ENDPOINTS[$NAME]}"
  if [[ "$ENTRY" == *" POST"* ]]; then
    URL="${ENTRY% POST}"
    HTTP_CODE=$(curl -sk -o /dev/null -w "%{http_code}" --max-time 10 -X POST -H "Content-Type: application/json" -d '{"query":"{ meta { apiVersion { x y z } } }"}' "$URL" 2>/dev/null || echo "000")
  else
    URL="$ENTRY"
    HTTP_CODE=$(curl -sk -o /dev/null -w "%{http_code}" --max-time 10 "$URL" 2>/dev/null || echo "000")
  fi
  if [ "$HTTP_CODE" -ge 200 ] && [ "$HTTP_CODE" -lt 400 ]; then
    pass "$NAME (HTTP $HTTP_CODE)"
  elif [ "$HTTP_CODE" = "000" ]; then
    fail "$NAME: timeout or unreachable"
  else
    warn "$NAME: HTTP $HTTP_CODE (may still work)"
  fi
done
echo ""

# ─── CHECK 6: Cron Jobs ───
echo -e "${BOLD}CHECK 6: Cron Jobs${RESET}"
CRON_OUTPUT=$(openclaw cron list 2>/dev/null || echo "CRON_ERROR")
if echo "$CRON_OUTPUT" | grep -q "CRON_ERROR"; then
  warn "Could not list cron jobs"
else
  if echo "$CRON_OUTPUT" | grep -q "scout-lit\|scout_lit"; then
    pass "Cron references scout-lit (v2)"
  elif echo "$CRON_OUTPUT" | grep -q "scout"; then
    warn "Cron references 'scout' (pre-v2) — update to 'scout-lit'"
  fi
  CRON_COUNT=$(echo "$CRON_OUTPUT" | grep -c "name:" || echo "0")
  pass "Found $CRON_COUNT cron jobs"
fi
echo ""

# ─── CHECK 7: Lens.org Removal ───
echo -e "${BOLD}CHECK 7: Lens.org Removal${RESET}"
LENS_REFS=$(grep -ri "lens.org\|lens\.org" "$HOME/.openclaw/" --include="*.md" --include="*.json" 2>/dev/null | grep -v ".git/" | wc -l || echo "0")
if [ "$LENS_REFS" -eq 0 ]; then
  pass "No Lens.org references found in deployed files"
else
  warn "Found $LENS_REFS Lens.org references — may need updating"
fi
echo ""

# ─── Summary ───
echo -e "${BOLD}=== Summary ===${RESET}"
echo -e "  Errors: $ERRORS"
echo -e "  Warnings: $WARNS"
if [ "$ERRORS" -eq 0 ]; then
  echo -e "  ${BOLD}Result: ALL CHECKS PASSED${RESET}"
else
  echo -e "  ${BOLD}Result: $ERRORS FAILURES — see above for fix instructions${RESET}"
fi
