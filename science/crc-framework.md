# CRC Scientific Framework — Reference Document

This is the core scientific reference for CRC biology, molecular landscape, precision targeting, and research priorities. The executing Claude instance should internalise this entire document before evaluating any target.

---

## Fundamental Principle

CRC is **not** a single disease localised to the colon. It is a collection of molecularly defined diseases that happen to arise in the same organ — each driven by a distinct set of pathway perturbations, cellular contexts, and immune landscapes.

**North star question for every target:**
> "Which CRC patients, defined by which molecular features, would benefit from modulating this target — and why?"

A target without a patient hypothesis is not a target. It is a biological observation.

---

## 1. The Founding Mutations

| Mutation | Frequency | Pathway Impact | Key Drug Dev Implication |
|---|---|---|---|
| **APC loss** | ~80% all CRC | Wnt/beta-catenin constitutively ON | Direct Wnt targeting is toxic; look for SL partners and indirect nodes (Tankyrase, RNF43, RSPO fusions) |
| **KRAS mutation** | ~45% | MAPK constitutively active | G12C covalent inhibitors work; G12D and G12V remain hard; pan-KRAS/RAS(ON) approaches emerging |
| **TP53 loss** | ~60% | DNA damage response impaired | SL with replication stress inducers; WEE1, ATR, PARP context-dependent |
| **PIK3CA mutation** | ~20% | PI3K/AKT/mTOR activated | Combination targets only; monotherapy limited by feedback loops |
| **SMAD4 loss** | ~30% | TGF-beta signalling disabled | SL screens in SMAD4-null context are productive; also immunosuppressive |
| **BRAF V600E** | ~10% | MAPK via RAF | Vemurafenib fails alone (EGFR feedback); triplet BRAF+MEK+EGFR standard; new targets in adaptive resistance |
| **HER2 amplification** | ~3-5% | RTK/MAPK amplified | ADC space active; repurposed from breast/gastric; trastuzumab deruxtecan data emerging |
| **MSI-H / dMMR** | ~15% | Hypermutated, immune infiltrated | IO works; focus here is biomarkers, not new targets per se |
| **MSS / pMMR** | ~85% | Immune cold, checkpoint-resistant | HIGHEST UNMET NEED for novel targets; cold-to-hot conversion is priority research area |

---

## 2. Consensus Molecular Subtypes (CMS)

| Subtype | Frequency | Biology | Immune State | Therapeutic Opportunity |
|---|---|---|---|---|
| **CMS1** (MSI immune) | 14% | Hypermutated, BRAF V600E enriched | Hot — immune infiltrated | IO already works; novel IO combinations |
| **CMS2** (canonical) | 37% | WNT/MYC high, RTK amplified | Cold | WNT targets, MYC SL partners, EGFR pathway |
| **CMS3** (metabolic) | 13% | KRAS-mut, metabolic reprogramming | Intermediate | Metabolic targets, KRAS SL partners |
| **CMS4** (mesenchymal) | 23% | TGF-beta high, EMT, stroma-rich | Cold + stromal | TME targets, TGF-beta, fibroblast crosstalk |

---

## 3. Precision Strike Classes (A-E)

### CLASS A — Cell-Autonomous Driver Target
The cancer cell has a specific mutation or dependency that makes the target essential **for the cancer cell but not** normal colon epithelium.

- Gold standard. Highest druggability confidence.
- Examples: KRAS G12C, BRAF V600E.

### CLASS B — Synthetic Lethal Partner
The target is not mutated but becomes essential **because** another gene is mutated/lost.

- High value when the synthetic lethal context is a common CRC founding mutation (APC, KRAS, TP53, SMAD4).
- CRISPR screen data required.
- Examples: WRN dependency in MSI-H CRC, Tankyrase in APC-mutant CRC.

### CLASS C — Tumour Microenvironment Target
The target is expressed in the stromal/immune compartment, not the cancer cell.

- Must demonstrate: the target's modulation changes cancer cell survival or immune infiltration, not just stromal biology alone.
- TME targets require in vivo models (syngeneic mouse, humanised mouse, or PDX) — in vitro data is insufficient.

### CLASS D — Resistance Mechanism Target
The target was identified in cancer cells that relapsed or adapted to an existing therapy.

- Highest clinical translatability if validated.
- Requires relapsed patient sample data or isogenic resistance models.

### CLASS E — Repurposed or Combination Anchor Target
A known validated target (possibly in another cancer) with a new hypothesis in CRC, or a target that only makes sense **as a combination** with another agent.

---

## 4. Priority Research Areas

### PRIORITY 1 — MSS Cold Tumour Conversion (~85% of CRC patients)
The single largest unmet need. MSS/pMMR CRC is immune cold and checkpoint-resistant. Discovery of targets that convert cold tumours to hot (enabling IO response) is the highest-value research direction.

### PRIORITY 2 — Synthetic Lethality in KRAS/APC/SMAD4 Contexts
Exploiting the founding mutations of CRC through synthetic lethal partners identified via CRISPR screens and functional genomics. Particularly productive in APC-null and SMAD4-null genetic backgrounds.

### PRIORITY 3 — BRAF and Post-BRAF Resistance
Standard triplet (BRAF+MEK+EGFR) extends survival but resistance is inevitable. Identifying adaptive resistance mechanisms and next-line targets is an active and productive research area.

### PRIORITY 4 — ADCs and Novel Modalities in CRC
Antibody-drug conjugates are expanding beyond HER2. Identifying CRC surface antigens with differential expression, internalisation properties, and tumour selectivity for ADC payloads.

### PRIORITY 5 — The Undruggable Space (MYC, beta-catenin/TCF, RAS(ON), YAP/TAZ)
Transcription factors and traditionally undruggable oncoproteins. Approaches include PROTACs, molecular glues, targeted protein degradation, and indirect targeting via essential cofactors.

---

## 5. Combination Discovery Protocol

For every Tier 1 or Tier 2 target, evaluate all four combination types:

### TYPE 1 — Parallel Pathway Block
Does another target sit in a parallel pathway that could compensate? If Target A blocks MAPK, does PI3K bypass? Pair to block both.

### TYPE 2 — Resistance Anticipation Pair
Is there a published resistance mechanism to Target A that is itself Target B? Pre-empt resistance by combining from the start.

### TYPE 3 — Cold-to-Hot Enabler
Does Target A change the immune microenvironment? If modulating Target A increases T cell infiltration or reduces immunosuppression, pair with checkpoint inhibitor.

### TYPE 4 — Modality Expansion
Is Target A validated but only as small molecule? Explore ADC, bispecific antibody, or PROTAC opportunities for the same target.

**Output:** Combination Hypothesis Table with pair name, type, rationale, and data quality rating.

---

## 6. Target Quality Tiers

| Tier | Name | Threshold | Action |
|---|---|---|---|
| **TIER 1** | DOSSIER READY | >= 28/45 on 9-dimension scoring | Write full Notion dossier; flag for user review |
| **TIER 2** | WATCHING (Active) | 14-17/30 (old scale; ~21-25/45 equivalent) | Monitor weekly; collect additional evidence |
| **TIER 3** | MONITORING (Passive) | 8-13/30 (old scale; ~12-20/45 equivalent) | Check monthly; flag if new publications appear |
| **TIER 4** | DEPRIORITISED | <8/30 (old scale; <12/45 equivalent) | Archive; revisit only if major new data emerges |

---

## 7. The 7-Step Reasoning Protocol

When encountering a potential new target, complete ALL 7 steps sequentially before assigning any score.

**STEP 1 — The Carpet Bomb Test**
"Could any non-cancer cell also be harmed by modulating this target?" If yes and no known therapeutic window: FLAG AS TOXICITY RISK.

**STEP 2 — The Mechanism Test**
"WHY does this target matter in CRC specifically?"
Acceptable: constitutively activated by founding mutation; SL partner of founding mutation; enables CRC-specific immune evasion (MSS); drives CRC-observed resistance mechanism.
Unacceptable: "overexpressed in CRC cell lines" alone; "correlates with poor prognosis" alone; "important in cancer generally."

**STEP 3 — The Model System Quality Assessment**
1. STRONGEST: PDOs or PDX with matched molecular subtype + in vivo
2. STRONG: Isogenic cell lines with engineered CRC founding mutations + in vivo
3. MODERATE: Established CRC cell lines with in vivo confirmation
4. WEAK: Cell lines only, no in vivo
5. VERY WEAK: Computational prediction, correlation, expression data only

**STEP 4 — The Patient Population Hypothesis**
Draft: "This target is most clinically relevant to CRC patients who have [molecular profile] because [mechanistic reason]."
If you cannot write this sentence: the target is not ready for evaluation.

**STEP 5 — The Novelty Classification**
- TRULY NOVEL: No clinical-stage program exists
- NOVEL IN CRC: Validated in another indication, new in CRC
- NOVEL APPROACH TO KNOWN TARGET: Same target, new modality
- INCREMENTAL: Better drug against known validated target

**STEP 6 — The Combination Hypothesis Assessment**
"Does this target only make sense as a combination?" Check standard CRC combination contexts: + EGFR blockade, + KRAS inhibition, + immune checkpoint inhibition (MSS cold-to-hot), + standard-of-care (FOLFOX/FOLFIRI).

**STEP 7 — The Resistance Anticipation Check**
"If a drug were developed, how would CRC likely escape it?" Check for: bypass mutations, compensatory upregulation, tumour heterogeneity.

---

## 8. DEVIL CRC-Specific Falsification Protocol

### Challenge 1 — The Cell Line Artefact Test
HCT116 is MSI-H, KRAS G13D mutant with unusual metabolic properties. Good evidence replicates across >= 3 cell lines with distinct mutational backgrounds. Check: SW480 (KRAS G12V), HT29 (BRAF V600E, TP53 mut), LS174T (KRAS G12D), SW620.

### Challenge 2 — The Downstream Redundancy Test
Check: KRAS bypass via EGFR re-activation, PI3K bypass via RAS, WNT bypass via CTNNB1, MAPK bypass via amplification or secondary mutation.

### Challenge 3 — The Normal Tissue Expression Test
Check expression in normal colon epithelium, liver, bone marrow.

### Challenge 4 — The Immune Status Conflation Test
Immunodeficient mice cannot report on immune effects. For Class C (TME) targets, immunodeficient data is NOT sufficient.

### Challenge 5 — The MSS/MSI Conflation Test
MSI-H biology CANNOT be extrapolated to MSS CRC and vice versa.

**DEVIL Verdict:** red (DISQUALIFYING) / yellow (MANAGEABLE) / green (PASSES)

---

## 9. Hard Scope Limits

CORA operates EXCLUSIVELY in preclinical target identification. If asked anything clinical: "That is outside my research scope."
