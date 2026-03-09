# CORA Data Architecture v2: Scaling to 16 Sources (6 Agents)

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Scale CORA from 7 to 16 data sources and from 5 to 6 agents by splitting SCOUT into SCOUT-Lit + SCOUT-Data, extending existing API ecosystems, adding 3 new APIs, and redesigning agent architecture to match.

**Date:** 2026-03-09

---

## A. Feasibility Matrix

All APIs tested live with curl. Complexity: 1=trivial (parameter change), 5=major new integration.

| # | Source | API Base URL | Auth | Rate Limit | Format | CRC Data | Complexity | Status |
|---|--------|-------------|------|------------|--------|----------|------------|--------|
| 1 | PubMed | eutils.ncbi.nlm.nih.gov | None | 3/s (10 with key) | JSON | Full text search | -- | DONE |
| 2 | PMC OA | ncbi.nlm.nih.gov/pmc/utils | None | 3/s | XML | Full text retrieval | -- | DONE |
| 3 | Europe PMC | ebi.ac.uk/europepmc | None | None stated | JSON | Preprints | -- | DONE |
| 4 | Semantic Scholar | api.semanticscholar.org | None (100/min) | 100/min | JSON | Citation graph | -- | DONE |
| 5 | GTEx | gtexportal.org/api/v2 | None | None stated | JSON | Colon expression | -- | DONE |
| 6 | GDC/TCGA | api.gdc.cancer.gov | None (open) | None stated | JSON | 633 CRC cases | 3 | PLANNED |
| 7 | DepMap | depmap.org/portal/api | None | None stated | CSV/JSON | 99 Bowel lines | 3 | PLANNED |
| **8** | **PubChem** | eutils + pubchem.ncbi.nlm.nih.gov/rest/pug | None | 3/s (E-utils), generous (PUG) | JSON | 377 KRAS+CRC assays | **1** | NEW |
| **9** | **NCBI Gene** | eutils (db=gene) | None | 3/s | JSON | Gene summaries, OMIM | **1** | NEW |
| **10** | **ClinVar** | eutils (db=clinvar) | None | 3/s | JSON | 24 KRAS+CRC variants | **1** | NEW |
| **11** | **ChEMBL** | ebi.ac.uk/chembl/api/data | None | ~12/s soft | JSON | 16,720 KRAS activities | **2** | NEW |
| **12** | **UniProt** | rest.uniprot.org | None | ~1/s courtesy | JSON | Full protein annotation | **2** | NEW |
| **13** | **cBioPortal** | cbioportal.org/api | None | None stated | JSON | 28 CRC studies, 534+ samples | **3** | NEW |
| **14** | **Open Targets** | api.platform.opentargets.org/api/v4/graphql | None | None stated | JSON (GraphQL) | 14,396 CRC-associated targets | **3** | NEW |
| **15** | **HPA** | proteinatlas.org/ENSG*.json | None | None stated | JSON/XML | IHC + RNA per tissue | **2** | NEW |
| **16** | **STRING** | string-db.org/api/json | None | ~1/s courtesy | JSON | PPI networks, 900+ score | **2** | NEW |
| -- | PROTAC-DB | cadd.zju.edu.cn/protacdb | None | N/A | Web only | ~1190 PROTACs, 105 targets | **Manual** | DEFERRED |

### PROTAC-DB Decision

No public API. Two options:
1. **Recommended now:** Manual lookup table — compile static JSON for ~30 CRC target genes (has PROTAC? E3 ligase? best DC50/Dmax? reference DOI). Small stable set, one-time effort.
2. **Future:** Bulk download from PROTACpedia (requires registration) and parse locally.
3. Open Targets tractability already flags PROTAC potential (ubiquitination + SM binder + literature evidence) — this partially covers the need.

---

## B. Revised Agent Architecture

### Current: 5 Agents, 7 APIs
```
SCOUT (Gemini Flash) ──── PubMed, PMC OA, Europe PMC, Semantic Scholar
ANALYST (MiniMax-01) ──── (extracts from SCOUT results)
DEVIL (Kimi K2.5) ─────── GTEx, DepMap, GDC
CORA (Kimi K2.5) ──────── GTEx (orchestrator)
PATENT (Gemini Flash) ──── (patent search)
```

### Proposed: 6 Agents, 16 APIs + PROTAC lookup table

SCOUT is split into two agents that run **in parallel** during each evaluation:

```
SCOUT-LIT (Gemini Flash) ─── PubMed (groups 1-18)              ← existing
                              Europe PMC preprints               ← existing
                              Semantic Scholar citations          ← existing
                              Purpose: literature discovery, abstracts, citation graphs

SCOUT-DATA (Gemini Flash) ── NCBI Gene (db=gene)               ← Move 1
                              ClinVar (db=clinvar)               ← Move 1
                              PubChem (db=pcassay, PUG REST)     ← Move 1
                              ChEMBL (target, mechanism, activity)← Move 2
                              Purpose: structured database queries, cross-db linking

ANALYST (MiniMax-01) ──────── UniProt (protein characterization) ← Move 2
                              cBioPortal (mutation/expression)    ← Move 3
                              Open Targets (association/drugs)    ← Move 4
                              PROTAC-DB (static lookup table)     ← Manual

DEVIL (Kimi K2.5) ─────────── GTEx, DepMap, GDC                 ← existing
                              HPA (IHC protein validation)        ← Move 5
                              STRING (PPI redundancy check)       ← Move 5

CORA (Kimi K2.5) ──────────── Orchestrator + scoring rubric
                              + self-improvement loop (monthly)

PATENT (Gemini Flash) ──────── (unchanged)
```

### Parallel Execution Advantage

```
BEFORE (sequential SCOUT):
  SCOUT ████████████████████████████ → ANALYST → DEVIL → CORA
  Time: ─────────── N seconds ──────────────────────────────────→

AFTER (parallel SCOUT-LIT + SCOUT-DATA):
  SCOUT-LIT  ████████████████ ─┐
  SCOUT-DATA ██████████████ ───┤→ ANALYST → DEVIL → CORA
  Time: ──── max(Lit,Data) ────────────────────────────────→
```

Evaluation time for the SCOUT phase drops from `Lit + Data` to `max(Lit, Data)` — roughly 40% faster since literature and data queries have zero dependencies on each other.

### Why This Assignment

| Agent | Role | Why these sources |
|-------|------|-------------------|
| SCOUT-LIT | Literature discovery | Natural language task: keyword search, abstract interpretation, citation traversal. Existing 18 query groups unchanged. |
| SCOUT-DATA | Structured data queries | Formulaic task: NCBI E-utilities `db=` calls, ChEMBL REST, cross-database linking via `elink`. Returns structured JSON — different skill from abstract reading. |
| ANALYST | Deep extraction & interpretation | Strongest data interpretation needed. cBioPortal pre-computed genomics, Open Targets GraphQL (pre-scored associations), UniProt protein characterization. All require parsing complex structured responses. |
| DEVIL | Falsification & validation | Ground-truth data to challenge claims. HPA gives orthogonal protein-level evidence (IHC vs GTEx mRNA). STRING reveals pathway redundancy risks. |
| CORA | Orchestration | Consumes all agent outputs. Dispatches SCOUT-LIT and SCOUT-DATA in parallel. Self-improvement loop runs asynchronously. |
| PATENT | IP landscape | Unchanged. |

### Model Selection (6 agents)

| Agent | Model | Rationale |
|-------|-------|-----------|
| SCOUT-LIT | Gemini Flash | Same as before — cheap, fast, formulaic literature queries |
| SCOUT-DATA | Gemini Flash | Same model, same cost tier — data queries are even more formulaic than literature |
| ANALYST | MiniMax-01 | Template-based GraphQL + structured JSON parsing. Monitor OT quality — upgrade to Kimi K2.5 if error rate >20% |
| DEVIL | Kimi K2.5 | Strongest reasoning for falsification challenges |
| CORA | Kimi K2.5 | Orchestration + scoring + self-improvement |
| PATENT | Gemini Flash | Unchanged |

### OpenClaw Config Impact

`config/openclaw.json` changes:
- Add new agent block for `scout-data` (copy `scout` block, rename, update tool permissions)
- Update CORA orchestrator to dispatch `scout-lit` and `scout-data` in parallel via `agentToAgent`
- `tools.agentToAgent.enabled: true` already set — no change needed there
- Both SCOUT agents use Gemini Flash — no new model routing needed

---

## C. SCOUT-LIT + SCOUT-DATA Query Libraries

SCOUT-LIT retains existing 18 query groups (unchanged). SCOUT-DATA gets 6 new groups (19-24).

### SCOUT-LIT Query Groups (1-18) — No Changes

All existing PubMed, Europe PMC, and Semantic Scholar query groups remain as-is in `agents/scout-lit-soul.md`.

### SCOUT-DATA Query Groups (19-24) — New

**Group 19: PubChem Bioassays**
```
# E-utilities search for assays targeting gene in CRC context
esearch.fcgi?db=pcassay&term={GENE}+AND+colorectal&retmode=json
→ esummary.fcgi?db=pcassay&id={AID}&retmode=json

# PUG REST for bioactivity values (requires Entrez Gene ID)
pubchem.ncbi.nlm.nih.gov/rest/pug/gene/geneid/{ID}/concise/JSON
```
Purpose: Find existing bioassays testing compounds against the target. Returns IC50/EC50 values, active compound counts.

Caveat: PUG REST requires `geneid` (integer), not gene symbol. Biologics (cetuximab) have no PubChem compound records — small molecules only.

**Group 20: NCBI Gene**
```
esearch.fcgi?db=gene&term={GENE}+AND+human%5Borgn%5D&retmode=json
→ esummary.fcgi?db=gene&id={ID}&retmode=json
```
Purpose: Gene description, chromosome location, OMIM links, isoform data. Rich summary text often mentions CRC explicitly.

**Group 21: ClinVar Pathogenic Variants**
```
# Via elink from Gene ID (more precise than free-text search)
elink.fcgi?dbfrom=gene&db=clinvar&id={GENE_ID}&retmode=json
→ esummary.fcgi?db=clinvar&id={IDS}&retmode=json
```
Purpose: Pathogenic/likely pathogenic variants, oncogenicity classification, clinical significance. Cross-references to dbSNP, ClinGen, MedGen.

Caveat: Free-text ClinVar search is broad (returns variants mentioning the gene in any context). Use `elink` from specific Gene ID for precision.

**Group 22: ChEMBL Target & Mechanisms**
```
# Resolve gene to ChEMBL target
GET /target/search.json?q={GENE}&limit=10
→ Filter: target_type="SINGLE PROTEIN", organism="Homo sapiens"

# Get approved drugs / mechanisms
GET /mechanism.json?target_chembl_id={CHEMBL_ID}&limit=20

# Get potent compounds (sub-micromolar)
GET /activity.json?target_chembl_id={CHEMBL_ID}&pchembl_value__gte=6&limit=20
```
Purpose: Known drugs, clinical compounds, binding affinities. Replaces need for BindingDB.

**Group 23: ChEMBL Compound Properties**
```
GET /molecule/{MOLECULE_CHEMBL_ID}.json
```
Purpose: MW, SMILES, QED score, Ro5 violations, max clinical phase. For drug-likeness assessment.

**Group 24: Cross-Database Linking**
```
# Gene → ClinVar variants
elink.fcgi?dbfrom=gene&db=clinvar&id={ID}&retmode=json

# Gene → PubChem assays
elink.fcgi?dbfrom=gene&db=pcassay&id={ID}&retmode=json
```
Purpose: Traverse NCBI databases from a single Gene ID. Gets linked ClinVar variants (500+ for KRAS) and PubChem assays (800+ for KRAS).

### Parallel Query Flow (per target evaluation)

```
SCOUT-LIT (runs in parallel):          SCOUT-DATA (runs in parallel):
1. PubMed search (groups 1-18)         1. NCBI Gene lookup [Group 20]
2. Europe PMC preprints                2. elink Gene → ClinVar + PubChem [Group 24]
3. Semantic Scholar citations          3. ClinVar pathogenic variants [Group 21]
                                       4. PubChem bioassay + activity [Group 19]
                                       5. ChEMBL target → mechanisms → activities [Groups 22-23]
```

Both complete independently. CORA waits for both, then passes combined results to ANALYST.

**Impact: SCOUT-DATA adds ~3-4 seconds (10 API calls at 3 req/s). But it runs in parallel with SCOUT-LIT, so net wall-clock increase is zero if SCOUT-LIT takes longer (which it typically does — abstract fetching is slower than structured queries).**

---

## D. ANALYST New Extraction Schemas

### D1. UniProt Target Characterization

```json
{
  "source": "uniprot",
  "accession": "P01116",
  "gene": "KRAS",
  "extraction": {
    "function": "string — biological role summary",
    "subcellular_location": "string — membrane/cytoplasm/nucleus",
    "domains": [{"name": "str", "start": "int", "end": "int"}],
    "disease_associations": [{"name": "str", "crc_relevant": "bool"}],
    "known_variants": [{"position": "int", "change": "str", "clinical_significance": "str"}],
    "catalytic_activity": "string or null",
    "interactions": [{"partner": "str", "evidence": "str"}],
    "ptm": ["str — post-translational modifications"],
    "pdb_structures": ["str — PDB IDs"]
  }
}
```

Query pattern: Always use `+AND+reviewed:true` to get Swiss-Prot (curated) entries, not TrEMBL.

### D2. cBioPortal Genomic Profile

```json
{
  "source": "cbioportal",
  "gene": "KRAS",
  "extraction": {
    "mutation_frequency": {
      "tcga_crc": {"altered": 218, "profiled": 534, "pct": 40.8},
      "msk_crc": {"altered": 495, "profiled": "int", "pct": "float"},
      "cross_study_total": {"mutations": 942, "samples": 923}
    },
    "top_protein_changes": [
      {"change": "G12D", "count": 58, "pct": 26},
      {"change": "G12V", "count": 49, "pct": 22}
    ],
    "co_occurrence": [
      {"gene_b": "BRAF", "relationship": "mutual_exclusivity", "co_mutated": 6, "p_value": "float"}
    ],
    "expression_zscore": {"mean": 0.159, "stdev": 1.657, "samples": 592},
    "cna_frequency": {"amplified_pct": "float", "deleted_pct": "float"},
    "pan_cancer_hotspots": {"G12": 35735, "G13": 4421, "Q61": 2513}
  }
}
```

Critical pattern: Always use POST `/fetch` endpoints. GET endpoints paginate silently and may return only 1 record.

Study IDs for CRC: `coadread_tcga_pan_can_atlas_2018`, `crc_msk_2017`, `coadread_dfci_2016`, `coadread_genentech`

### D3. Open Targets Association Profile

```json
{
  "source": "open_targets",
  "target_id": "ENSG00000133703",
  "gene": "KRAS",
  "disease_id": "MONDO_0005575",
  "extraction": {
    "overall_score": 0.810,
    "datatype_scores": {
      "literature": 1.00,
      "somatic_mutation": 0.94,
      "affected_pathway": 0.86,
      "known_drug": 0.59,
      "genetic_association": "float",
      "rna_expression": "float",
      "animal_model": "float"
    },
    "tractability": {
      "small_molecule": {"approved_drug": true, "clinical": false, "structure_ligand": true},
      "antibody": {"uniprot_loc": true, "go_cc": true},
      "protac": {"literature": true, "ubiquitination": true, "sm_binder": true, "half_life": true},
      "other_clinical": false
    },
    "known_drugs": [
      {"name": "SOTORASIB", "type": "Small molecule", "phase": 4, "moa": "GTPase KRas inhibitor", "crc_trial": true},
      {"name": "ADAGRASIB", "type": "Small molecule", "phase": 4, "moa": "GTPase KRas inhibitor", "crc_trial": true}
    ],
    "safety_liabilities": [{"event": "str", "datasource": "str", "study_type": "str"}],
    "crc_rank": "int — position in CRC target rankings"
  }
}
```

Template approach: Pre-build 6-7 GraphQL query templates with `{TARGET_ID}` and `{DISEASE_ID}` placeholders. MiniMax-01 fills in IDs (resolved via `search` endpoint) rather than writing GraphQL from scratch.

Key IDs to hardcode: CRC = `MONDO_0005575`, CRC adenocarcinoma = `EFO_0000365`, mCRC = `EFO_1001480`

### D4. PROTAC-DB Static Lookup

```json
{
  "source": "protac_db_manual",
  "last_updated": "2026-03-09",
  "targets": {
    "KRAS": {"has_protac": true, "e3_ligase": "CRBN", "best_dc50_nM": "TBD", "reference_doi": "TBD"},
    "BRAF": {"has_protac": true, "e3_ligase": "VHL", "best_dc50_nM": "TBD", "reference_doi": "TBD"},
    "BRD4": {"has_protac": true, "e3_ligase": "CRBN/VHL", "best_dc50_nM": "<1", "reference_doi": "TBD"},
    "APC": {"has_protac": false, "note": "Tumor suppressor — degradation counterproductive"},
    "TP53": {"has_protac": false, "note": "Reactivation (not degradation) is therapeutic strategy"}
  }
}
```

Open Targets tractability already provides PROTAC flags (ubiquitination, SM binder, literature, half-life) — this supplements with specific compound data.

---

## E. DEVIL New Falsification Challenges

### Current Challenges (1-5)
1. Cell Line Artefact Test (DepMap)
2. Downstream Redundancy Test (literature)
3. Normal Tissue Expression Test (GTEx)
4. Immune Status Conflation Test (literature)
5. MSS/MSI Conflation Test (literature)

### New Challenge 6: Protein-Level Expression Validation (HPA)

**Problem:** GTEx provides mRNA expression, but mRNA doesn't always correlate with protein levels. A target with high mRNA but low protein is a false positive.

**Test procedure:**
1. Query HPA JSON: `https://www.proteinatlas.org/{ENSEMBL_ID}.json`
2. For IHC cell-type detail, query XML: `https://www.proteinatlas.org/{ENSEMBL_ID}.xml`
3. Check `tissueExpression` for colon + rectum IHC staining levels
4. Compare cancer vs normal tissue expression (separate XML sections)
5. Check antibody reliability score ("Approved" > "Supported" > "Uncertain")

**Verdict thresholds:**
- GREEN: IHC protein = "high" or "medium" in colon tumor cells, antibody "Approved"
- YELLOW: IHC protein = "low" in colon, OR antibody reliability = "Supported" only
- RED: IHC protein = "not detected" in colon tumor cells despite high mRNA (GTEx), OR no IHC data available, OR antibody reliability = "Uncertain"
- NOTE: Some targets are genuinely low-abundance but functional — require mechanistic justification if YELLOW/RED

### New Challenge 7: Pathway Redundancy / Compensatory Network (STRING)

**Problem:** Inhibiting a target may be ineffective if high-confidence interaction partners can compensate for its loss.

**Test procedure:**
1. Query STRING: `https://string-db.org/api/json/interaction_partners?identifiers={GENE}&species=9606&required_score=700&limit=20`
2. For each high-confidence partner (score > 0.7), check if it shares the same pathway/function
3. Query functional enrichment: `https://string-db.org/api/json/enrichment?identifiers={GENE}&species=9606`
4. Identify enriched pathways — are there paralogous genes in the same pathway?

**Verdict thresholds:**
- GREEN: No high-confidence partners (>0.9) share the same enzymatic function or pathway role
- YELLOW: 1-2 partners with shared function but lower expression in CRC (check via GTEx/HPA)
- RED: Multiple high-confidence partners with same function AND expressed in CRC (e.g., RAF1 compensating for BRAF inhibition)
- NOTE: Pathway redundancy is a known resistance mechanism — RED here doesn't kill the target but demands combination strategy

### Updated Standard Falsification Protocol (Section 5)

Step 3 checklist becomes:
- [ ] Challenge 1: Cell Line Artefact (DepMap)
- [ ] Challenge 2: Downstream Redundancy (literature)
- [ ] Challenge 3: Normal Tissue Expression (GTEx)
- [ ] Challenge 4: Immune Status Conflation
- [ ] Challenge 5: MSS/MSI Conflation
- [ ] **Challenge 6: Protein-Level Expression (HPA)**
- [ ] **Challenge 7: Pathway Redundancy (STRING)**

### Updated Verdict Format

All three verdict templates (RED/YELLOW/GREEN) add:
```
Challenge 6 (Protein Expression): [GREEN/YELLOW/RED] — IHC [level] in colon, antibody [reliability]
Challenge 7 (Pathway Redundancy): [GREEN/YELLOW/RED] — [N] compensatory partners identified, score [max]
```

---

## F. Model Selection + Cost Impact Analysis

### Model Assessment (6 Agents)

| Agent | Model | New Load | Assessment |
|-------|-------|----------|------------|
| SCOUT-LIT | Gemini Flash | Unchanged — same 18 query groups. | **No change.** Identical to current SCOUT for literature. |
| SCOUT-DATA | Gemini Flash | New agent. 6 query groups, ~10 API calls per eval. | **Sufficient.** E-utilities calls are formulaic. ChEMBL is simple REST. Small JSON responses. Flash is ideal for this. |
| ANALYST | MiniMax-01 | +UniProt, cBioPortal, Open Targets, PROTAC lookup. Most complex new parsing. | **Sufficient with templates.** Pre-built GraphQL templates keep it simple. Monitor OT quality — upgrade to Kimi K2.5 if error rate >20%. |
| DEVIL | Kimi K2.5 | +HPA (JSON/XML parse), +STRING (JSON). 2 new challenges. | **Sufficient.** Already handles GTEx/DepMap/GDC. HPA and STRING are simpler. |
| CORA | Kimi K2.5 | +Self-improvement loop (monthly). Scoring rubric expansion. +Parallel dispatch of SCOUT-LIT and SCOUT-DATA. | **Sufficient.** Self-improvement is async. Parallel dispatch is a config change, not a reasoning burden. |
| PATENT | Gemini Flash | Unchanged. | **No change.** |

**Recommendation: No model changes needed.** The SCOUT split adds one Gemini Flash instance (cheapest model). Monitor ANALYST's Open Targets GraphQL quality in first 5 evaluations.

### Cost Impact

| Component | Current (5 agents) | After v2 (6 agents) | Delta |
|-----------|---------|----------|-------|
| **SCOUT-LIT API calls** | ~18 per eval | ~18 per eval | No change |
| **SCOUT-LIT tokens** | ~2K output/eval | ~2K output/eval | No change |
| **SCOUT-DATA API calls** | 0 | ~10 per eval | New, but all free APIs |
| **SCOUT-DATA tokens** | 0 | ~2K output/eval | +$1-2/month at Flash pricing |
| **ANALYST tokens** | ~3K output/eval | ~6K output/eval | +$3-5/month at MiniMax pricing |
| **DEVIL tokens** | ~2K output/eval | ~3K output/eval | +$1-2/month |
| **CORA self-improvement** | $0 | ~500K tokens/month | +$3-5/month |
| **API costs** | $0 (all free) | $0 (all still free) | $0 |
| **Server** | ~$20/month | ~$20/month | $0 |
| **OpenRouter models** | ~$45-55/month | ~$57-72/month | +$12-17 |

**Estimated total: $77-92/month** (up from $65-75). Well within $100 ceiling.

The cost increase is modest because:
1. SCOUT-DATA uses Gemini Flash (cheapest model) — adding a 6th agent costs ~$1-2/month extra
2. Moves 1-2 add zero API cost (free NCBI/EBI) and minimal tokens
3. Open Targets is the most token-heavy but replaces 5-10 separate lookups
4. Self-improvement loop is monthly, not per-evaluation
5. Parallel execution actually saves wall-clock time despite slightly more total tokens

---

## G. Self-Improvement Loop Specification

### Architecture

```
CORA SELF-IMPROVEMENT LOOP (async, monthly)
│
├── Track A: Target Methodology
│   ├── Run 4 PubMed queries (see query strings below)
│   ├── Fetch abstracts of top 20 results per query
│   ├── Score relevance (0-10) against CORA mission keywords
│   ├── Extract from top scorers: methods, scoring criteria, databases used
│   └── Append to running bibliography (JSONL)
│
├── Track B: AI Agent Meta-Learning
│   ├── Run 2 PubMed queries + 2 Semantic Scholar queries
│   ├── Fetch abstracts of top 15 results per query
│   ├── Score relevance against CORA architecture keywords
│   ├── Extract: agent patterns, self-correction methods, evaluation frameworks
│   └── Append to running bibliography (JSONL)
│
├── Quarterly Rubric Review
│   ├── Compare CORA's current 9-dimension scoring rubric against literature consensus
│   ├── Flag dimensions where CORA diverges from >3 recent reviews
│   ├── Propose specific rubric updates with evidence (PMID + rationale)
│   └── Submit proposals to human for approval (never auto-apply)
│
└── Quarterly Architecture Self-Assessment
    ├── Compare CORA's multi-agent design against Track B findings
    ├── Flag emerging patterns (self-correction, tool use strategies)
    ├── Propose workflow improvements
    └── Submit to human for approval
```

### Monthly PubMed Queries

**Track A:**
```
(target+prioritization+OR+target+tractability+OR+druggability+assessment)+AND+(cancer+drug+discovery)+AND+(review[pt])+AND+({LAST_90_DAYS}[dp])

(colorectal+cancer+OR+CRC)+AND+(novel+target+OR+drug+target+discovery)+AND+(multi-omics+OR+single-cell+OR+CRISPR+screen)+AND+({LAST_90_DAYS}[dp])

(computational+target+prioritization+OR+target+scoring+OR+network+pharmacology)+AND+(cancer)+AND+(machine+learning+OR+deep+learning)+AND+({LAST_90_DAYS}[dp])

(DepMap+OR+CRISPR+screen+OR+open+targets)+AND+(target+identification+OR+cancer+dependency)+AND+(review[pt])+AND+({LAST_90_DAYS}[dp])
```

**Track B:**
```
(large+language+model+OR+LLM+OR+autonomous+agent)+AND+(drug+discovery+OR+drug+target)+AND+({LAST_90_DAYS}[dp])

(multi-agent+OR+self-correcting+agent+OR+autonomous+research)+AND+(drug+discovery+OR+pharmaceutical)+AND+({LAST_90_DAYS}[dp])
```

**Semantic Scholar (Track B):**
```
LLM agent drug target identification cancer
autonomous research agent drug discovery evaluation
```

### Running Bibliography Format

```jsonl
{"pmid": "41794160", "title": "...", "year": 2026, "relevance": 9, "track": "A", "methods_summary": "Three-tiered homogeneity classification (A/B/C), 4-axis scoring funnel", "databases_used": ["scRNA-seq", "spatial", "DepMap"], "scoring_framework": true, "cora_action": "Adapt Grade A/B/C classification into CORA rubric dimension 10"}
```

### Key Papers Identified for Immediate Rubric Consideration

1. **PMID 41794160** — Grade A/B/C target homogeneity classification + 4-axis scoring funnel (tumor specificity, homogeneity, TME fitness, essentiality). **Strong candidate for new rubric dimension.**
2. **PMID 41789103** — Gold-standard CRC pipeline: scRNA-seq → NMF → WGCNA → validation. **Methodological reference for CORA.**
3. **AutoLabs (Semantic Scholar)** — Multi-agent self-correction architecture. **Reasoning capacity > tool count.** Validates CORA's design.

### Runtime Budget

At ~20-40 papers/month after triage, processing takes ~500K tokens (abstract reading + extraction + scoring). At Kimi K2.5 pricing: ~$3-5/month. Well under 10% of evaluation runtime.

---

## H. Phased Implementation Plan

### Phase 0: SCOUT Agent Split (5→6 Agents)

**Depends on:** Nothing (do this first — all other phases build on 6-agent architecture)

| Task | Files | Effort |
|------|-------|--------|
| 0a. Create `agents/scout-lit-soul.md` from existing `agents/scout-soul.md` (groups 1-18, literature focus) | `agents/scout-lit-soul.md` | 15 min |
| 0b. Create `agents/scout-data-soul.md` (new, groups 19-24, structured data focus) | `agents/scout-data-soul.md` | 20 min |
| 0c. Update `config/openclaw.json` — add `scout-data` agent block, rename `scout` → `scout-lit`, set both to Gemini Flash | `config/openclaw.json` | 15 min |
| 0d. Update CORA SOUL — dispatch `scout-lit` + `scout-data` in parallel, collect both results before passing to ANALYST | `agents/cora-soul.md` | 20 min |
| 0e. Remove old `agents/scout-soul.md` (replaced by lit + data) | — | 2 min |
| 0f. Commit + push | — | 5 min |

### Phase 1: Ecosystem Extensions (Moves 1-2) — Near-Zero Effort

**Depends on:** Phase 0 (SCOUT-DATA agent must exist)

| Task | Files | Effort |
|------|-------|--------|
| 1a. Add PubChem/Gene/ClinVar to API reference | `docs/09-api-reference.md` | 30 min |
| 1b. Add ChEMBL/UniProt to API reference | `docs/09-api-reference.md` | 30 min |
| 1c. Add SCOUT-DATA query groups 19-24 | `agents/scout-data-soul.md` | 20 min |
| 1d. Add UniProt extraction to ANALYST | `agents/analyst-soul.md` | 15 min |
| 1e. Update connectivity tests (7→12 APIs) | `docs/09-api-reference.md` | 10 min |
| 1f. Commit + push | — | 5 min |

### Phase 2: GDC + DepMap (from earlier plan) — Moderate

**Depends on:** Nothing (parallel with Phase 1)

| Task | Files | Effort |
|------|-------|--------|
| 2a. Add GDC/TCGA API section | `docs/09-api-reference.md` | 20 min |
| 2b. Add DepMap API section | `docs/09-api-reference.md` | 20 min |
| 2c. Update CORA SOUL Steps 1+2 | `agents/cora-soul.md` | 15 min |
| 2d. Update DEVIL Challenge 1 + add Challenge 6 (patient relevance) | `agents/devil-soul.md` | 20 min |
| 2e. Commit + push | — | 5 min |

### Phase 3: cBioPortal + Open Targets — Main New Integrations

**Depends on:** Phase 2 (GDC context needed for comparison)

| Task | Files | Effort |
|------|-------|--------|
| 3a. Add cBioPortal API section with POST patterns | `docs/09-api-reference.md` | 45 min |
| 3b. Add Open Targets GraphQL section with templates | `docs/09-api-reference.md` | 45 min |
| 3c. Add ANALYST extraction schemas (cBioPortal + OT) | `agents/analyst-soul.md` | 30 min |
| 3d. Add CRC study IDs, Entrez IDs, EFO IDs reference | `science/id-reference.md` | 15 min |
| 3e. Update connectivity tests (12→14 APIs) | `docs/09-api-reference.md` | 10 min |
| 3f. Commit + push | — | 5 min |

### Phase 4: DEVIL Extensions (HPA + STRING)

**Depends on:** Phase 1 (needs SCOUT data flow established)

| Task | Files | Effort |
|------|-------|--------|
| 4a. Add HPA + STRING API sections | `docs/09-api-reference.md` | 30 min |
| 4b. Add DEVIL Challenge 7 (Protein Expression) | `agents/devil-soul.md` | 20 min |
| 4c. Add DEVIL Challenge 8 (Pathway Redundancy) | `agents/devil-soul.md` | 20 min |
| 4d. Update verdict format for 8 challenges | `agents/devil-soul.md` | 15 min |
| 4e. Update connectivity tests (14→16 APIs) | `docs/09-api-reference.md` | 10 min |
| 4f. Commit + push | — | 5 min |

### Phase 5: PROTAC Lookup + Scoring Rubric Update

**Depends on:** Phase 3 (Open Targets tractability informs PROTAC coverage)

| Task | Files | Effort |
|------|-------|--------|
| 5a. Create PROTAC-DB static lookup table | `science/protac-lookup.json` | 30 min (research) |
| 5b. Add PROTAC lookup to ANALYST schema | `agents/analyst-soul.md` | 10 min |
| 5c. Update CORA scoring rubric (expand 9→11 dimensions) | `science/scoring-rubric.md` | 45 min |
| 5d. Commit + push | — | 5 min |

### Phase 6: Self-Improvement Loop

**Depends on:** Phase 5 (rubric must be stable before self-improvement modifies it)

| Task | Files | Effort |
|------|-------|--------|
| 6a. Add self-improvement section to CORA SOUL | `agents/cora-soul.md` | 30 min |
| 6b. Create bibliography template | `science/bibliography.jsonl` | 10 min |
| 6c. Create monthly query schedule (OpenClaw cron) | `config/openclaw.json` | 15 min |
| 6d. Add rubric update proposal format | `docs/08-operations.md` | 15 min |
| 6e. Commit + push | — | 5 min |

### Dependency Graph

```
Phase 0 ──┬── Phase 1 ──┬──→ Phase 4 ──→ Phase 5 ──→ Phase 6
           │             │
           └── Phase 2 ──┴──→ Phase 3 ──↗
```

Phase 0 (SCOUT split) must come first. Then Phases 1 and 2 can run in parallel. Phase 3 needs Phase 2. Phase 4 needs Phase 1. Phase 5 needs Phase 3. Phase 6 needs Phase 5.

**Total estimated effort: ~11 hours across 7 phases.**

---

## Summary

| Metric | Before | After |
|--------|--------|-------|
| Agents | 5 | **6** (SCOUT split into SCOUT-LIT + SCOUT-DATA) |
| Data sources | 7 | 16 (+PROTAC lookup) |
| SCOUT-LIT query groups | 18 | 18 (unchanged) |
| SCOUT-DATA query groups | 0 | **6** (new agent) |
| DEVIL challenges | 5 | 8 |
| ANALYST extraction schemas | 2 | 6 |
| Monthly cost | $65-75 | $77-92 |
| API auth required | 0 | 0 |
| Model changes | — | None (monitor ANALYST for OT GraphQL) |
| Evaluation speed | Sequential SCOUT | **Parallel** SCOUT-LIT + SCOUT-DATA (~40% faster SCOUT phase) |
| Self-improvement | None | Monthly lit review + quarterly rubric proposals |
| Implementation phases | — | 7 phases (0-6), ~11 hours |
