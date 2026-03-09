---
title: "CORA -- Colorectal Oncology Research Agent"
subtitle: "System Overview for Domain Experts"
date: "March 2026"
geometry: margin=2.5cm
fontsize: 11pt
header-includes:
  - \usepackage{booktabs}
  - \usepackage{longtable}
  - \usepackage{array}
  - \renewcommand{\arraystretch}{1.3}
---

# What Is CORA?

CORA (Colorectal Oncology Research Agent) is an automated literature surveillance system for **preclinical CRC drug target identification**. It reads approximately 700 new abstracts per week across PubMed, bioRxiv, patent filings, and preprint servers -- work no single researcher can keep up with -- and distils them into a ranked shortlist of promising drug targets with structured dossiers.

CORA does not replace scientific judgment. It compresses the literature firehose into a scored, falsified, structured shortlist so the researcher spends their time **evaluating the best candidates** rather than finding them.

It runs on OpenClaw, an open-source multi-agent platform (the operating system that lets multiple AI agents coordinate). Total running cost is approximately $65--75 per month.

\bigskip

# The Team -- 5 AI Agents

Think of it as a virtual research group. Each agent has a specific role and personality.

| Agent | Role | Personality |
|:------|:-----|:------------|
| **CORA** (coordinator) | The PI. Scores targets, makes tier decisions, writes dossiers, sends daily briefs. | Rigorous, methodical. Will not cut corners on scoring. Will not override a negative verdict without new evidence. |
| **SCOUT** | Literature surveillance. Scans all new publications daily, triages by relevance. | Fast, broad, systematic. Runs 18 query groups covering CRISPR screens to TME targets to PROTACs. |
| **ANALYST** | Deep-reads full papers flagged by SCOUT. Extracts structured data (target, mechanism, model system, CRC subtype). | Thorough, detail-oriented. Reads entire papers, not just abstracts. |
| **DEVIL** | Falsification specialist -- a built-in sceptic. Applies 5 CRC-specific challenges to every candidate. Issues RED/YELLOW/GREEN verdicts. | Adversarial by design. Its job is to find the fatal flaw. A RED verdict blocks the target from advancing. |
| **PATENT** | Competitive intelligence. Weekly sweeps of Lens.org patents, ClinicalTrials.gov, and ChEMBL. | Surveillance-focused. Reports what is already out there. |

\bigskip

# How It Works -- The Daily Cycle

1. **SCOUT** runs 18 search queries overnight, scans approximately 100 abstracts per day, scores relevance 1--10, and queues anything scoring 6 or above for deep reading.

2. **ANALYST** reads the full papers and extracts structured evidence: target, mechanism, model system, CRC subtype, and key findings.

3. **CORA** runs every new target through a **7-step reasoning protocol**, then scores it on 9 dimensions (out of 45 points).

4. **DEVIL** challenges any target approaching the dossier threshold with 5 CRC-specific tests.

5. Targets that pass all gates receive a full **Notion dossier**. All findings appear in a daily **Telegram brief** at 08:00 UTC.

**Weekly:** Cross-links targets for combination hypotheses (parallel pathway block, resistance anticipation, cold-to-hot enabler, modality expansion).

**Monthly:** Re-scores all active targets and self-educates on new assessment frameworks.

\newpage

# The Scoring System -- 9 Dimensions (/45)

Each target is scored 0--5 on nine dimensions. A score of "INSUFFICIENT" (no data exists) is distinct from 0 (negative evidence).

| \# | Dimension | Score 0 | Score 5 |
|:--|:----------|:--------|:--------|
| 1 | Mechanistic Causality | Correlation or expression only | Causal genetic perturbation data |
| 2 | CRC Founding Mutation Context | No connection to APC/KRAS/TP53/SMAD4/BRAF | Direct mechanistic link to a founding mutation |
| 3 | Model System Quality | Computational only | PDO + PDX with matched CRC molecular subtype |
| 4 | Patient Population Hypothesis | Cannot identify which patients | Specific, testable biomarker hypothesis |
| 5 | Druggability | No known binding site | Validated pocket with existing tool compound |
| 6 | Novelty | Known target, incremental advance | First-in-class, no clinical programme |
| 7 | Competitive Landscape | 3+ active clinical programmes | Open space, 0 programmes |
| 8 | Resistance Landscape | Known total resistance | No known resistance mechanisms |
| 9 | Combination/Monotherapy Potential | Additive only, no mono signal | Monotherapy AND rational combination hypothesis |

## Dossier Thresholds

- **Standard:** 28/45 or higher to trigger a full dossier
- **Priority exception:** 23/45 or higher for MSS cold-to-hot or SL in KRAS/APC/SMAD4 (high unmet need justifies a lower evidence bar)

## Fatal Flaw Flags (Override Any Score)

| Fatal Flaw | Definition |
|:-----------|:-----------|
| Undruggable | No binding site, no degrader hypothesis, no validated approach |
| No CRC Link | All evidence from other cancers, no mechanistic CRC rationale |
| Saturated Competition | 3+ programmes in Phase I or later for the same target in CRC |
| Toxicity, No Window | Essential in normal colon, liver, or bone marrow with no differential |

\newpage

# DEVIL's 5 CRC-Specific Challenges

Every candidate target must survive all five challenges before it can advance:

1. **Cell Line Artefact** -- Is this finding real biology or a cell line quirk?
2. **Redundancy** -- Will the pathway simply compensate?
3. **Normal Tissue Toxicity** -- Will this harm healthy colon, liver, or bone marrow?
4. **Immune Status** -- Has this been properly tested in the right immune context?
5. **MSS/MSI Conflation** -- Is MSI-H evidence being wrongly claimed for MSS patients?

**Verdicts:**

- **RED** -- Disqualifying. Target is blocked from advancing. CORA cannot override without new evidence addressing DEVIL's specific objection.
- **YELLOW** -- Manageable weaknesses. Target classified as Tier 2 (Watching) with specific gaps noted.
- **GREEN** -- Passes all challenges. Eligible for Tier 1 dossier if scoring threshold is also met.

\bigskip

# Target Classification

| Class | Description | Example |
|:------|:-----------|:--------|
| **A** -- Cell-Autonomous Driver | Cancer-specific mutation or dependency. Gold standard. | KRAS G12C, BRAF V600E |
| **B** -- Synthetic Lethal Partner | Essential only because a founding mutation exists. Requires CRISPR data. | WRN in MSI-H, Tankyrase in APC-mut |
| **C** -- TME Target | Stromal or immune compartment. Must show in vivo impact. | CAF-targeted approaches |
| **D** -- Resistance Mechanism | Identified in relapsed or adapted cells. Highest translatability. | Post-BRAF bypass targets |
| **E** -- Repurposed/Combination Anchor | Known target, new CRC hypothesis, or combination-only rationale. | Existing drugs in new CRC context |

\bigskip

# Target Tiers

| Tier | Name | Threshold | Action |
|:-----|:-----|:----------|:-------|
| 1 | Dossier Ready | 28/45+ (or 23+ for P1--2), all gates pass, DEVIL green/yellow | Full Notion dossier, flag for user |
| 2 | Watching | 21--27/45 or gate failure | Monitor weekly, collect evidence |
| 3 | Monitoring | 12--20/45 | Check monthly |
| 4 | Deprioritised | Below 12/45, fatal flaw, or DEVIL RED | Archive, revisit only on major new data |

\newpage

# 5 Priority Research Areas

1. **MSS Cold-to-Hot Conversion** (approximately 85\% of CRC patients) -- the highest unmet need in CRC immunotherapy
2. **Synthetic Lethality in KRAS/APC/SMAD4** -- exploiting founding mutations present in the majority of CRC patients
3. **Post-BRAF Adaptive Resistance** -- next-line targets after triplet therapy
4. **ADCs and Novel Modalities** -- CRC surface antigens beyond HER2
5. **The Undruggable Space** -- MYC, beta-catenin/TCF, RAS(ON), YAP/TAZ via PROTACs and degraders

\bigskip

# The 18 Search Query Groups

SCOUT runs queries organised by research focus:

**Base queries (daily):**
Molecular subtypes and drivers | Resistance mechanisms | Transcription factors and undruggables | Tumour microenvironment | Metabolic vulnerabilities | CRISPR and functional genomics | Preprints (Europe PMC) | Patents (Lens.org)

**Targeted queries (daily):**
KRAS synthetic lethality | APC/Wnt synthetic lethality | SMAD4 synthetic lethality | MSS cold-to-hot conversion | ADC targets in CRC | Post-BRAF resistance | EGFR resistance | CRISPR screens (broad) | STING/cGAS in MSS CRC | PROTAC and targeted degradation

**Computational sources (weekly):**
DepMap (CRC-selective gene dependencies) | OpenTargets (validated targets with tractability) | ChEMBL (compounds with in vivo CRC data, pre-Phase II)

\bigskip

# What the User Receives

**Daily (Telegram brief at 08:00 UTC):**
Papers reviewed, new targets flagged, score changes, DEVIL verdicts issued, notable signals.

**On demand (Notion dossiers for Tier 1 targets):**
10-section structured format -- executive summary, target biology, full score breakdown, evidence table, mechanistic hypothesis, druggability assessment, competitive landscape, open questions, recommendation, and references with DOIs.

**Ad-hoc queries via Telegram:**
`/query <target>` for current status | `/registry` for the full scorecard | `/status` for pipeline state | `/dossier <target>` to trigger a dossier write.
