# PubMed & Data Source Query Library

All queries used by CORA agents for literature surveillance, target discovery, and evidence gathering.

---

## PubMed Base Queries (Groups 1-8)

### Group 1 — Molecular Subtypes and Drivers
Searches for novel targets, synthetic lethal partners, and CRISPR screen results in CRC.

```
("colorectal cancer" OR "colorectal neoplasm") AND ("novel target" OR "synthetic lethal" OR "CRISPR screen") AND ("2024"[pdat]:"2026"[pdat])
```

### Group 2 — Resistance Mechanisms
Searches for drug resistance mechanisms, adaptive resistance, and pathway-level escape in CRC.

```
("CRC" OR "colorectal") AND ("drug resistance" OR "acquired resistance" OR "adaptive resistance") AND ("mechanism" OR "pathway" OR "kinase") AND ("2024"[pdat]:"2026"[pdat])
```

### Group 3 — Transcription Factors and Undruggables
Searches for epigenetic and chromatin remodelling targets with in vivo or organoid validation.

```
("colorectal cancer") AND ("transcription factor" OR "epigenetic" OR "chromatin remodelling") AND ("in vivo" OR "xenograft" OR "organoid") AND ("2024"[pdat]:"2026"[pdat])
```

### Group 4 — Tumour Microenvironment
Searches for stromal, fibroblast, and ECM targets with therapeutic potential in CRC.

```
("colorectal") AND ("cancer-associated fibroblast" OR "tumour stroma" OR "ECM remodelling") AND ("drug target" OR "therapeutic") AND ("2024"[pdat]:"2026"[pdat])
```

### Group 5 — Metabolic Targets
Searches for metabolic vulnerabilities and dependencies in colon/rectal cancer.

```
("colon cancer" OR "rectal cancer") AND ("metabolic" OR "metabolism" OR "mitochondrial") AND ("vulnerability" OR "dependency" OR "target") AND ("2025"[pdat]:"2026"[pdat])
```

### Group 6 — CRISPR / Functional Genomics
Searches for genome-wide screens and DepMap data identifying essential genes in CRC.

```
("colorectal" OR "CRC") AND ("genome-wide screen" OR "CRISPR screen" OR "dependency map" OR "DepMap") AND ("essential gene" OR "lethal" OR "vulnerability")
```

### Group 7 — Preprints (Europe PMC)
Searches for CRC preprints with in vivo/PDX/organoid methods. Run on Europe PMC, not PubMed.

```
(TITLE:"colorectal cancer") AND (METHODS:("in vivo" OR "PDX" OR "organoid")) AND (SRC:PPR) SORT_BY:date
```

### Group 8 — Patent & Prior Art Sweep (Google Patents)
Searches for CRC-related drug target and inhibitor patents. Run via web_search on Google Patents (site:patents.google.com).

```
site:patents.google.com "colorectal cancer" ("drug target" OR "inhibitor" OR "therapeutic" OR "antibody-drug conjugate")
```

```
site:patents.google.com "colorectal cancer" "{TARGET_NAME}" ("inhibitor" OR "antibody" OR "compound" OR "composition")
```

---

## Module 2 — Targeted Queries (Groups 9-18)

Note: Group numbers match SCOUT-LIT SOUL ordering. File order below may differ; canonical order is in `agents/scout-lit-soul.md`.

### Group 9 — KRAS Synthetic Lethality
Searches for synthetic lethal partners of KRAS mutations (G12D, G12V) identified via CRISPR/RNAi screens or DepMap.

```
("colorectal" OR "CRC") AND ("KRAS" OR "KRAS G12D" OR "KRAS G12V") AND ("synthetic lethal" OR "synthetic lethality") AND ("CRISPR" OR "RNAi screen" OR "DepMap") AND ("2022"[pdat]:"2026"[pdat])
```

### Group 10 — APC / Wnt Synthetic Lethality
Searches for dependencies and synthetic lethal partners in APC-mutant / Wnt-activated CRC using isogenic or genome-wide screen approaches.

```
("colorectal" OR "colon cancer") AND ("APC" OR "beta-catenin" OR "Wnt") AND ("synthetic lethal" OR "essential gene" OR "dependency") AND ("isogenic" OR "genome-wide screen") AND ("2022"[pdat]:"2026"[pdat])
```

### Group 16 — SMAD4 Synthetic Lethality
Searches for vulnerabilities and dependencies specific to SMAD4-deficient CRC.

```
("colorectal") AND ("SMAD4") AND ("dependency" OR "vulnerability" OR "synthetic lethal") AND ("2022"[pdat]:"2026"[pdat])
```

### Group 11 — MSS Cold-to-Hot Conversion
Searches for strategies to sensitise MSS/pMMR CRC to immunotherapy — the highest unmet need (Priority 1).

```
("microsatellite stable" OR "MSS" OR "pMMR") AND ("colorectal cancer" OR "CRC") AND ("immunotherapy" OR "checkpoint" OR "T cell infiltration") AND ("combination" OR "convert" OR "sensitise") AND ("2023"[pdat]:"2026"[pdat])
```

### Group 12 — ADC Targets in CRC
Searches for novel ADC targets with preclinical validation (xenograft/PDX) in CRC.

```
("colorectal cancer" OR "CRC") AND ("antibody-drug conjugate" OR "ADC") AND ("preclinical" OR "xenograft" OR "PDX") AND ("novel target" OR "expression" OR "efficacy") AND ("2023"[pdat]:"2026"[pdat])
```

### Group 13 — Post-BRAF Resistance
Searches for resistance and bypass mechanisms emerging after BRAF V600E-targeted therapy in CRC.

```
("BRAF V600E" OR "BRAF-mutant") AND ("colorectal" OR "CRC") AND ("resistance" OR "relapse" OR "bypass") AND ("novel target" OR "mechanism") AND ("2023"[pdat]:"2026"[pdat])
```

### Group 14 — EGFR Resistance
Searches for resistance mechanisms to anti-EGFR therapy (cetuximab, panitumumab) in CRC.

```
("cetuximab" OR "panitumumab" OR "anti-EGFR") AND ("colorectal" OR "CRC") AND ("resistance" OR "bypass") AND ("novel" OR "target" OR "mechanism") AND ("2023"[pdat]:"2026"[pdat])
```

### Group 15 — CRISPR Screens (Broad)
Broad search for genome-wide CRISPR screen results identifying essential genes or vulnerabilities in CRC.

```
("colorectal" OR "CRC" OR "colon cancer") AND ("genome-wide CRISPR" OR "CRISPR screen" OR "CRISPR-Cas9 screen") AND ("essential" OR "dependency" OR "vulnerability" OR "lethal") AND ("2022"[pdat]:"2026"[pdat])
```

### Group 17 — STING / cGAS in MSS CRC
Searches for innate immune pathway activation (STING/cGAS) as a strategy to convert cold MSS tumours. Relates to Priority 1.

```
("colorectal" OR "CRC") AND ("STING" OR "cGAS" OR "innate immune") AND ("immunotherapy" OR "combination" OR "cold tumour") AND ("2023"[pdat]:"2026"[pdat])
```

### Group 18 — PROTAC / Targeted Protein Degradation
Searches for PROTAC, molecular glue, and targeted degradation approaches in CRC. Relates to Priority 5 (undruggable space).

```
("colorectal" OR "colon cancer") AND ("PROTAC" OR "degrader" OR "molecular glue" OR "targeted protein degradation") AND ("2023"[pdat]:"2026"[pdat])
```

---

## Computational / API Data Source Queries

### DepMap API
Identifies CRC-selective gene dependencies from the Cancer Dependency Map.

```
Query: CRC cell line dependencies
Filter: CERES score < -0.5 in >= 70% of CRC lines BUT < 20% of non-CRC lines
```

Rationale: A CERES score below -0.5 indicates the gene is likely essential for cell viability. Requiring this in >= 70% of CRC lines while < 20% of non-CRC lines identifies CRC-selective dependencies (potential therapeutic window).

### OpenTargets API
Retrieves genetically and pharmacologically validated CRC targets with tractability assessments.

```
Query: colorectal cancer
Filters:
  - Genetic association (GWAS, somatic mutation)
  - Known drugs (any phase)
  - Tractability score (small molecule, antibody, or other modality)
```

Rationale: OpenTargets aggregates genetic association, expression, and drug data. Filtering by tractability ensures targets have at least a theoretical path to druggability.

### ChEMBL API
Identifies compounds with in vivo CRC data that have not yet advanced to Phase II, indicating early-stage validated targets.

```
Query: colorectal cancer indication
Filters:
  - Compounds with in vivo data
  - No Phase II or later clinical trial
```

Rationale: Compounds with in vivo data but no Phase II represent targets where preclinical validation exists but clinical development is early or stalled — potential opportunities for novel approaches or repurposing.

---

## Additional Data Sources (Groups 19, 20-26)

### Group 19 — Preprint Sweep (bioRxiv/medRxiv)
SCOUT-LIT queries bioRxiv and medRxiv APIs for recent CRC preprints.
See SCOUT-LIT SOUL for curl templates.

### Groups 20-25 — Structured Database Queries (SCOUT-DATA)
See SCOUT-DATA SOUL for PubChem, NCBI Gene, ClinVar, ChEMBL, and Cross-Database queries.

### Group 26 — OpenAlex Academic Graph (SCOUT-DATA)
SCOUT-DATA queries OpenAlex API for citation networks, institutional tracking, and broad academic coverage.
See SCOUT-DATA SOUL for curl templates.
