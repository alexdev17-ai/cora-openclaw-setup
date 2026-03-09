# DepMap + TCGA/GDC API Integration Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add DepMap (cell line dependency/drug sensitivity) and GDC/TCGA (patient tumor genomics) APIs to CORA's data sources, enabling the agent system to cross-reference cell line models against patient tumor data.

**Architecture:** Two new API sections in `docs/09-api-reference.md`, updates to CORA SOUL (Steps 1 and 3) and DEVIL SOUL (Challenges 1 and new Challenge 6), plus connectivity verification tests. Follows the same integration pattern used for GTEx.

**Tech Stack:** REST APIs (JSON), curl, no authentication required for either API (open-access data only).

---

## Research Summary

### DepMap Portal API

| Property | Value |
|----------|-------|
| Base URL | `https://depmap.org/portal/api` |
| Spec | Swagger 2.0 at `/api/swagger.json` |
| Auth | None required |
| Rate limits | Undocumented (be courteous, 1-2 req/s) |
| Current release | DepMap Public 25Q3 (2025-09-25) |
| CRC lineage | "Bowel" (`BOWEL`), 99 cell line models |
| Endpoints | 24 total across 6 tag groups |

**Key endpoints for CORA:**
- `GET /download/gene_dep_summary` — CSV of all genes with dependency counts, selectivity, essentiality (CRISPR Chronos + RNAi)
- `GET /download/datasets` — list all downloadable datasets (35 available)
- `GET /download/files` — signed URLs for bulk CSV files (GCS)
- `POST /download/custom` — async subset download by dataset + gene + cell line (returns task ID)
- `POST /download/custom_mutation_table` — async mutation table subset
- `GET /task/{id}` — poll async task status, get download URL on SUCCESS
- `GET /context_explorer/context_search_options` — lineage/molecular subtype metadata

**CRC driver gene dependency (CRISPR Chronos, 1186 lines screened):**

| Gene | Dependent Lines | Selective |
|------|----------------|-----------|
| KRAS | 619 | Yes |
| PIK3CA | 483 | Yes |
| APC | 346 | No |
| SOX9 | 231 | Yes |
| BRAF | 105 | Yes |
| NRAS | 99 | Yes |
| TCF7L2 | 94 | Yes |
| FBXW7 | 56 | Yes |
| SMAD4 | 31 | No |
| TP53 | 5 | No |

**Molecular subtypes available:** KRAS (212 models), APC_LoF (84), BRAF p.V600E (137), MSI (112), PIK3CA (106), TP53_LoF (1080)

**Limitation:** The `/download/custom` POST endpoint returned internal errors during testing — may require specific parameter encoding. Fallback: use `/download/gene_dep_summary` (full CSV, parse client-side) or direct GCS file URLs from `/download/files`.

### GDC/TCGA API

| Property | Value |
|----------|-------|
| Base URL | `https://api.gdc.cancer.gov` |
| Docs | `https://docs.gdc.cancer.gov/API/Users_Guide/Getting_Started/` |
| Auth | None for open-access data (mutations, expression, clinical, CNV) |
| Rate limits | Undocumented |
| Data release | 45.0 (Dec 2025), API v7.10.1 |
| CRC projects | TCGA-COAD (461 cases), TCGA-READ (172 cases) = 633 total |

**Key endpoints for CORA:**

| Endpoint | Purpose | Method |
|----------|---------|--------|
| `/status` | Health check | GET |
| `/projects/{id}` | Project summary | GET |
| `/cases` | Clinical/demographic data | GET |
| `/ssm_occurrences` | Per-case somatic mutations with AA changes | GET |
| `/cnv_occurrences` | Per-case copy number events | GET |
| `/gene_expression/values` | Direct expression values (no file download!) | POST |
| `/analysis/top_mutated_genes_by_project` | Mutation frequency ranking | GET |
| `/analysis/survival` | Kaplan-Meier survival data | GET |
| `/genes` | Gene metadata by Ensembl ID | GET |

**TCGA-COAD data (461 cases):** SNV (8,900 files), CNV (6,040), Expression (1,978), Clinical (995), Methylation (1,665), Proteome (363)

**Verified mutation counts in TCGA-COAD:**
- APC: 493 SSM occurrences
- TP53: 253 SSM occurrences
- KRAS: 192 SSM occurrences

**Query format:** JSON filter objects (URL-encoded for GET, JSON body for POST). Supports operators: `=`, `in`, `and`, `or`, `>`, `<`. Pagination via `size` (max 10,000) and `from`.

**Key Ensembl IDs:** APC=ENSG00000134982, KRAS=ENSG00000133703, TP53=ENSG00000141510, BRAF=ENSG00000157764, PIK3CA=ENSG00000121879

---

## Feasibility Assessment

| Criterion | DepMap | GDC/TCGA |
|-----------|--------|----------|
| Open access | Yes | Yes (processed data) |
| Auth needed | No | No |
| Zscaler blocked? | Unlikely (not AI-categorized) | Unlikely |
| Agent-friendly | Moderate — async pattern, CSV parsing | Excellent — JSON REST, direct queries |
| Rate limits | Unknown, be courteous | Unknown, be courteous |
| CRC data quality | 99 Bowel cell lines, 1186 screened | 633 CRC patient cases |
| Value for CORA | High — validates target dependency in CRC models | High — patient tumor mutation/expression landscape |

**Verdict: Both APIs are fully feasible. GDC is the cleaner integration (pure JSON REST). DepMap requires handling async tasks and CSV parsing but provides irreplaceable cell line dependency data.**

---

## Integration Design

### Where each API fits in the CORA 7-Step Protocol:

| CORA Step | Current Sources | + DepMap | + GDC/TCGA |
|-----------|----------------|----------|------------|
| Step 1: Carpet Bomb Test | GTEx (expression) | Gene dependency in Bowel lines | — |
| Step 2: Mechanism Deep Dive | PubMed | — | Mutation frequency in CRC patients |
| Step 3: Model System Quality | PubMed | Cell line validation data | Patient cohort size/demographics |
| Step 5: Resistance Anticipation | PubMed | Drug sensitivity (GDSC/PRISM) | — |

### Where each API fits in DEVIL falsification:

| DEVIL Challenge | Current | + DepMap | + GDC/TCGA |
|----------------|---------|----------|------------|
| Challenge 1: Cell Line Artefact | Manual lit check | **Mandatory**: cross-line dep replication | — |
| New Challenge 6: Patient Relevance | — | — | **New**: verify mutation freq in patient tumors |

---

## Tasks

### Task 1: Add GDC/TCGA API Section to API Reference

**Files:**
- Modify: `docs/09-api-reference.md` (append after GTEx section)

**Step 1: Read current API reference file**

Run: `cat docs/09-api-reference.md | wc -l` to get current line count.

**Step 2: Append GDC/TCGA API section**

Add the following after the GTEx section (Section 5), as Section 6:

```markdown
## 6. GDC/TCGA API (CORA + DEVIL -- patient tumor genomics)

The Genomic Data Commons (GDC) provides programmatic access to TCGA (The Cancer Genome Atlas) data.
CORA uses this for patient tumor mutation landscape, gene expression, clinical data, and survival analysis.

### Base URL

    https://api.gdc.cancer.gov

### Authentication

No authentication required for open-access data (processed mutations, expression, clinical, CNV, methylation, proteomics).
Controlled-access data (aligned reads, raw mutations, germline) requires a GDC token -- CORA does not need these.

### Rate Limits

No documented rate limits. Use 1-2 requests/second for metadata queries.

### CRC Projects

| Project | Description | Cases | Files |
|---------|-------------|-------|-------|
| TCGA-COAD | Colon Adenocarcinoma | 461 | 28,900 |
| TCGA-READ | Rectum Adenocarcinoma | 172 | 10,274 |

### Key Gene Ensembl IDs

| Gene | Ensembl ID |
|------|------------|
| APC | ENSG00000134982 |
| KRAS | ENSG00000133703 |
| TP53 | ENSG00000141510 |
| BRAF | ENSG00000157764 |
| PIK3CA | ENSG00000121879 |
| SMAD4 | ENSG00000141646 |

### Endpoints

#### 6a. API Status

    curl -sk https://api.gdc.cancer.gov/status

#### 6b. Project Summary

    curl -sk "https://api.gdc.cancer.gov/projects/TCGA-COAD?pretty=true&expand=summary,summary.data_categories"

#### 6c. Somatic Mutations by Gene (SSM Occurrences)

Query KRAS mutations in TCGA-COAD:

    curl -sk "https://api.gdc.cancer.gov/ssm_occurrences?filters=%7B%22op%22%3A%22and%22%2C%22content%22%3A%5B%7B%22op%22%3A%22in%22%2C%22content%22%3A%7B%22field%22%3A%22case.project.project_id%22%2C%22value%22%3A%5B%22TCGA-COAD%22%5D%7D%7D%2C%7B%22op%22%3A%22in%22%2C%22content%22%3A%7B%22field%22%3A%22ssm.consequence.transcript.gene.symbol%22%2C%22value%22%3A%5B%22KRAS%22%5D%7D%7D%5D%7D&fields=ssm.consequence.transcript.gene.symbol,ssm.consequence.transcript.aa_change,ssm.genomic_dna_change,case.case_id&size=5&pretty=true"

Replace `KRAS` with any gene symbol. Returns amino acid changes, genomic coordinates, and case IDs.

#### 6d. Copy Number Variation by Gene

    curl -sk "https://api.gdc.cancer.gov/cnv_occurrences?filters=%7B%22op%22%3A%22and%22%2C%22content%22%3A%5B%7B%22op%22%3A%22in%22%2C%22content%22%3A%7B%22field%22%3A%22case.project.project_id%22%2C%22value%22%3A%5B%22TCGA-COAD%22%5D%7D%7D%2C%7B%22op%22%3A%22in%22%2C%22content%22%3A%7B%22field%22%3A%22cnv.consequence.gene.symbol%22%2C%22value%22%3A%5B%22APC%22%5D%7D%7D%5D%7D&size=5&pretty=true"

#### 6e. Gene Expression Values (Direct -- No File Download)

POST request returns expression values directly:

    curl -sk -X POST 'https://api.gdc.cancer.gov/gene_expression/values' \
      -H 'Content-Type: application/json' \
      -d '{"case_ids":["CASE_UUID"],"gene_ids":["ENSG00000133703","ENSG00000141510"],"tsv_units":"uqfpkm","format":"json"}'

Requires case UUIDs (get from /cases endpoint) and Ensembl gene IDs.

#### 6f. Clinical Data

    curl -sk "https://api.gdc.cancer.gov/cases?filters=%7B%22op%22%3A%22in%22%2C%22content%22%3A%7B%22field%22%3A%22project.project_id%22%2C%22value%22%3A%5B%22TCGA-COAD%22%5D%7D%7D&fields=case_id,submitter_id,demographic.gender,demographic.race,demographic.vital_status,diagnoses.age_at_diagnosis,diagnoses.primary_diagnosis,diagnoses.tumor_stage&size=10&pretty=true"

#### 6g. Top Mutated Genes

    curl -sk "https://api.gdc.cancer.gov/analysis/top_mutated_genes_by_project?filters=%7B%22op%22%3A%22%3D%22%2C%22content%22%3A%7B%22field%22%3A%22cases.project.project_id%22%2C%22value%22%3A%22TCGA-COAD%22%7D%7D&size=20&fields=gene_id,symbol,name&pretty=true"

#### 6h. Survival Analysis

    curl -sk "https://api.gdc.cancer.gov/analysis/survival?filters=%7B%22op%22%3A%22%3D%22%2C%22content%22%3A%7B%22field%22%3A%22cases.project.project_id%22%2C%22value%22%3A%22TCGA-COAD%22%7D%7D&pretty=true"

### Query Pattern for CORA

1. **Resolve gene symbol** — use directly in filter (no Ensembl lookup needed for mutations/CNV)
2. **Query both projects** — always query TCGA-COAD and TCGA-READ together: `"value":["TCGA-COAD","TCGA-READ"]`
3. **Check mutation frequency** — SSM occurrences `pagination.total` gives total mutations; compare against 633 total CRC cases
4. **Check expression** — use `/gene_expression/values` POST with Ensembl IDs for direct comparison
5. **Verify clinical relevance** — `/analysis/top_mutated_genes_by_project` shows if target is recurrently mutated

### POST Filter Alternative (for Complex Queries)

For queries with many filter conditions, use POST to avoid URL length limits:

    curl -sk -X POST 'https://api.gdc.cancer.gov/ssm_occurrences' \
      -H 'Content-Type: application/json' \
      -d '{
        "filters": {
          "op": "and",
          "content": [
            {"op": "in", "content": {"field": "case.project.project_id", "value": ["TCGA-COAD", "TCGA-READ"]}},
            {"op": "in", "content": {"field": "ssm.consequence.transcript.gene.symbol", "value": ["KRAS"]}}
          ]
        },
        "fields": "ssm.consequence.transcript.gene.symbol,ssm.consequence.transcript.aa_change,ssm.genomic_dna_change",
        "size": 20,
        "pretty": true
      }'

### Verification Test

    curl -sk "https://api.gdc.cancer.gov/status" | grep -q "OK" && echo "GDC API: PASS" || echo "GDC API: FAIL"
```

**Step 3: Run verification test**

Run: `curl -sk "https://api.gdc.cancer.gov/status"`
Expected: JSON with `"status": "OK"`

**Step 4: Commit**

```bash
git add docs/09-api-reference.md
git commit -m "docs: add GDC/TCGA API section to API reference"
```

---

### Task 2: Add DepMap API Section to API Reference

**Files:**
- Modify: `docs/09-api-reference.md` (append after GDC section)

**Step 1: Append DepMap API section as Section 7**

```markdown
## 7. DepMap Portal API (CORA + DEVIL -- cell line dependency and drug sensitivity)

The Cancer Dependency Map (DepMap) provides genome-scale CRISPR/RNAi loss-of-function screens
and drug sensitivity data across >1,800 cell lines. CORA uses this to validate that a target
is functionally required in CRC cell lines (not just expressed/mutated).

### Base URL

    https://depmap.org/portal/api

### Authentication

No authentication required. All data is public.

### Rate Limits

No documented rate limits. Use 1-2 requests/second.

### Swagger Spec

Full OpenAPI spec: `https://depmap.org/portal/api/swagger.json`

### CRC Context

- Lineage: **Bowel** (subtype_code: `BOWEL`), 99 cell line models
- Key molecular subtypes: KRAS (212 models), MSI (112), APC_LoF (84), BRAF_V600E (137), PIK3CA (106)

### Endpoints

#### 7a. Gene Dependency Summary (Primary Endpoint)

Returns CSV with dependency counts across all genes and both CRISPR/RNAi datasets:

    curl -sk "https://depmap.org/portal/api/download/gene_dep_summary"

Response columns: `Entrez Id, Gene, Dataset, Dependent Cell Lines, Cell Lines with Data, Strongly Selective, Common Essential`

**CRC driver gene results (CRISPR Chronos, 1186 lines):**

| Gene | Dependent Lines | Selective | Essential |
|------|----------------|-----------|-----------|
| KRAS | 619 | Yes | No |
| PIK3CA | 483 | Yes | No |
| APC | 346 | No | No |
| BRAF | 105 | Yes | No |
| TP53 | 5 | No | No |

Interpretation: "Strongly Selective" = dependency enriched in specific lineages (good target).
"Common Essential" = required in all lines (bad target — too toxic).

#### 7b. Available Datasets

    curl -sk "https://depmap.org/portal/api/download/datasets"

Key datasets for CRC:
- `Chronos_Combined` — CRISPR gene effect scores (primary dependency data)
- `expression` — Gene expression (TPM)
- `mutations_hotspot` — Hotspot mutations
- `mutations_damaging` — Damaging mutations
- `copy_number_relative` — Copy number (log2)
- `GDSC1_AUC` / `GDSC2_AUC` — Sanger drug sensitivity
- `CTRP_AUC` — CTD^2 drug sensitivity
- `Rep_all_single_pt` — PRISM Repurposing drug sensitivity

#### 7c. Bulk File Downloads

    curl -sk "https://depmap.org/portal/api/download/files"

Returns CSV with signed Google Cloud Storage URLs for all release files.
Key files: `CRISPRGeneEffect.csv`, `CRISPRGeneDependency.csv`, `OmicsExpressionProteinCodingGenesTPMLogp1.csv`

#### 7d. Custom Dataset Download (Async)

    curl -sk -X POST "https://depmap.org/portal/api/download/custom?datasetId=Chronos_Combined&featureLabels=KRAS&dropEmpty=true&addCellLineMetadata=true"

Returns: `{"id": "<task_id>", "state": "PENDING", ...}`

Poll task: `curl -sk "https://depmap.org/portal/api/task/<task_id>"`
When `state` = `SUCCESS`, download from `result.downloadUrl`.

**Note:** This endpoint may require specific parameter encoding. Fallback to gene_dep_summary CSV parsing.

#### 7e. Context Explorer — Lineage/Subtype Metadata

    curl -sk "https://depmap.org/portal/api/context_explorer/context_search_options"

Returns all available lineages and molecular subtypes with model counts.

### Query Pattern for CORA

1. **Quick check** — `/download/gene_dep_summary` → parse CSV for target gene → check `Strongly Selective` and `Dependent Cell Lines`
2. **Interpret score** — Chronos gene effect < -0.5 = dependency; < -1.0 = strong dependency
3. **Cross-reference lineage** — check if Bowel (CRC) lines are among dependent lines
4. **Drug sensitivity** — if target has known inhibitors, check GDSC/PRISM AUC in Bowel lines
5. **Compare CRISPR vs RNAi** — both datasets available; concordance increases confidence

### Verification Test

    curl -sk "https://depmap.org/portal/api/download/gene_dep_summary" | head -1 | grep -q "Entrez" && echo "DepMap API: PASS" || echo "DepMap API: FAIL"
```

**Step 2: Run verification test**

Run: `curl -sk "https://depmap.org/portal/api/download/gene_dep_summary" | head -1`
Expected: CSV header containing `Entrez Id,Gene,Dataset,...`

**Step 3: Commit**

```bash
git add docs/09-api-reference.md
git commit -m "docs: add DepMap API section to API reference"
```

---

### Task 3: Update CORA SOUL with GDC/TCGA Integration

**Files:**
- Modify: `agents/cora-soul.md` (Step 1 and Step 2 of 7-Step Protocol)

**Step 1: Read current CORA SOUL**

Read `agents/cora-soul.md`, locate the 7-Step Reasoning Protocol.

**Step 2: Add GDC query to Step 2 (Mechanism Deep Dive)**

After the existing Step 2 content, add instructions for CORA to check patient mutation frequency:

```markdown
    **MANDATORY: GDC/TCGA Patient Mutation Check**
    For every target, query GDC for mutation frequency in CRC patients:
    - Query `/ssm_occurrences` for target gene in TCGA-COAD + TCGA-READ
    - Report: total SSM occurrences / 633 CRC cases = mutation frequency
    - If mutation frequency > 10%: flag as "recurrently mutated — strong patient relevance"
    - If mutation frequency < 2%: flag as "rarely mutated — verify alternative evidence for relevance"
    - Also query `/analysis/top_mutated_genes_by_project` to see target's rank
```

**Step 3: Add DepMap query to Step 1 (Carpet Bomb Test)**

After the existing GTEx mandatory check in Step 1, add:

```markdown
    **MANDATORY: DepMap Dependency Check**
    For every target, query DepMap gene dependency summary:
    - Check if target is "Strongly Selective" in CRISPR (Chronos_Combined)
    - Report: number of dependent lines / 1186 total screened
    - If Strongly Selective = True: GOOD — target dependency is lineage-enriched
    - If Common Essential = True: WARNING — target is essential in most cell lines (toxicity risk)
    - If Dependent Cell Lines < 10 (CRISPR): WARNING — weak functional dependency
```

**Step 4: Commit**

```bash
git add agents/cora-soul.md
git commit -m "feat: add GDC mutation + DepMap dependency checks to CORA protocol"
```

---

### Task 4: Update DEVIL SOUL with New Validation Checks

**Files:**
- Modify: `agents/devil-soul.md` (Challenge 1 and new Challenge 6)

**Step 1: Read current DEVIL SOUL**

Read `agents/devil-soul.md`, locate Section 4 (CRC-Specific Challenges).

**Step 2: Strengthen Challenge 1 (Cell Line Artefact Test) with DepMap**

Add mandatory DepMap cross-validation to Challenge 1:

```markdown
    **MANDATORY: DepMap Cross-Line Replication**
    Query DepMap gene dependency summary for the target gene:
    - If Strongly Selective AND >50 dependent lines (CRISPR): PASS — dependency replicates across many lines
    - If <10 dependent lines: RED FLAG — dependency may be cell-line-specific artefact
    - Compare CRISPR vs RNAi dependent line counts — concordance strengthens evidence
    - Check if Common Essential: if True, dependency is not cancer-specific (toxicity concern)
```

**Step 3: Add Challenge 6 (Patient Tumor Relevance Test)**

Add new challenge after Challenge 5:

```markdown
### Challenge 6: Patient Tumor Relevance Test

**Problem:** A target may show dependency in cell lines but be irrelevant in actual patient tumors
(not mutated, not overexpressed, not amplified in the patient population).

**Test procedure:**
1. Query GDC `/ssm_occurrences` for target in TCGA-COAD + TCGA-READ
2. Query GDC `/cnv_occurrences` for target in TCGA-COAD + TCGA-READ
3. Query GDC `/analysis/top_mutated_genes_by_project` for TCGA-COAD

**Verdict thresholds:**
- GREEN: Target mutated in >10% of CRC cases OR in top 20 mutated genes
- YELLOW: Target mutated in 2-10% of cases, or CNV-altered but not mutated
- RED: Target mutated in <2% of cases AND no CNV alterations AND no expression evidence
- NOTE: Some targets are valid despite low mutation frequency (e.g., downstream effectors, synthetic lethal partners) — require explicit mechanistic justification if RED
```

**Step 4: Update Standard Falsification Protocol (Section 5) to include Challenge 6**

Add Challenge 6 to the Step 3 checklist.

**Step 5: Update Verdict Format (Section 6) to include Challenge 6 in all three templates**

Add `Challenge 6: Patient Tumor Relevance` line to RED, YELLOW, and GREEN verdict templates.

**Step 6: Commit**

```bash
git add agents/devil-soul.md
git commit -m "feat: add DepMap cross-validation + patient relevance challenge to DEVIL"
```

---

### Task 5: Update Connectivity Verification Tests

**Files:**
- Modify: `docs/09-api-reference.md` (master connectivity test section, currently 5 APIs → 7)

**Step 1: Locate the master connectivity test section**

Find the section with the 5-API verification block (PubMed, PMC OA, Europe PMC, Semantic Scholar, GTEx).

**Step 2: Add GDC and DepMap tests**

```bash
# 6. GDC/TCGA API
curl -sk "https://api.gdc.cancer.gov/status" | grep -q "OK" && echo "GDC API: PASS" || echo "GDC API: FAIL"

# 7. DepMap Portal API
curl -sk "https://depmap.org/portal/api/download/gene_dep_summary" | head -1 | grep -q "Entrez" && echo "DepMap API: PASS" || echo "DepMap API: FAIL"
```

Update the test count from "5 APIs" to "7 APIs" in any surrounding text.

**Step 3: Run all 7 connectivity tests to verify**

Run the full test suite.

**Step 4: Commit**

```bash
git add docs/09-api-reference.md
git commit -m "feat: add GDC + DepMap to master connectivity verification (7 APIs)"
```

---

### Task 6: Push to Both Remotes

**Step 1: Review all changes**

```bash
git log --oneline -5
git diff HEAD~4..HEAD --stat
```

**Step 2: Push to corporate origin**

```bash
git push origin main
```

**Step 3: Push to personal remote**

```bash
git push personal main
```

---

## Post-Implementation Notes

- **Zscaler risk:** Both `api.gdc.cancer.gov` and `depmap.org` are NIH/Broad Institute domains — unlikely to be blocked as "AI" sites. Verify from corporate network.
- **Future enhancement:** DepMap's async `/download/custom` endpoint could enable precise per-cell-line queries if parameter encoding is resolved. The gene_dep_summary CSV is sufficient for now.
- **Future enhancement:** Consider adding cBioPortal API as a complementary patient genomics source (provides pre-computed mutation frequencies, co-occurrence analysis, and OncoPrint visualizations).
- **Total API count after integration:** 7 (PubMed, PMC OA, Europe PMC, Semantic Scholar, GTEx, GDC/TCGA, DepMap)
