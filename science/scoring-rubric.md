# Target Scoring Rubric — 9-Dimension /45 System

---

## 9-Dimension Scoring Table

Each dimension is scored 0-5. Total maximum: 45.

| # | Dimension | 0 (Lowest) | 5 (Highest) |
|---|---|---|---|
| 1 | **Mechanistic Causality** | Correlation/expression only | Target is a driver: causal evidence from genetic perturbation |
| 2 | **CRC Founding Mutation Context** | No connection to APC/KRAS/TP53/SMAD4/BRAF | Direct mechanistic link to >= 1 dominant CRC founding mutation |
| 3 | **Model System Quality** | Computational or expression only | PDO + PDX in vivo with matched CRC molecular subtype |
| 4 | **Patient Population Hypothesis** | Cannot identify which patients | Specific, testable biomarker hypothesis |
| 5 | **Druggability** | No known binding site | Validated binding pocket; existing tool compound |
| 6 | **Novelty** | Known validated target; incremental | First-in-class biology; no clinical program |
| 7 | **Competitive Landscape** | >= 3 active clinical programs | Open space: 0 clinical programs |
| 8 | **Resistance Landscape** | Known resistance that completely abrogates benefit | No known resistance mechanisms |
| 9 | **Combination or Monotherapy Potential** | Only additive; no monotherapy signal | Credible monotherapy AND rational combination hypothesis |

---

## Scoring Methodology Notes

### Aggregation Method
- Default: sum of 9 dimensions (simple additive, /45).
- **Consider harmonic mean** for aggregation as an alternative or supplement. The harmonic mean penalises uneven evidence profiles — a target scoring 5/5/5/5/5/0/0/0/0 would be pulled down significantly compared to a target scoring 3/3/3/3/3/3/3/3/3, even though both sum to 25. This rewards balanced evidence across all dimensions.

### INSUFFICIENT as a Valid Score
- When evidence **does not exist** for a dimension (not that evidence is weak, but that no data has been generated), assign **INSUFFICIENT** rather than 0.
- 0 means "evidence exists and it is negative/poor."
- INSUFFICIENT means "we cannot score this because no relevant data exists."
- A target with >= 3 INSUFFICIENT dimensions is not scorable and should not receive an aggregate score. It requires targeted evidence gathering before evaluation.

### Fatal Flaw Flags
The following conditions **override the aggregate score** regardless of total. A target with any of these is disqualified from dossier readiness:

| Fatal Flaw | Definition |
|---|---|
| **Undruggable** | No known or predicted binding site; no degrader/PROTAC hypothesis; intrinsically disordered protein with no validated approach |
| **No CRC Link** | All evidence is from other cancer types with no mechanistic reason to believe CRC relevance |
| **Saturated Competition** | >= 3 programs in Phase I or later for the same target in CRC specifically |
| **Toxicity with No Window** | Target is essential in normal colon epithelium, liver, or bone marrow with no known differential expression or context-dependent dependency |

If a fatal flaw is present: document it, halt scoring, and classify as TIER 4 (DEPRIORITISED) regardless of other dimension scores.

---

## Dossier Readiness Thresholds

### Quantitative Gate
- **Standard threshold:** >= 28/45 to trigger full dossier write
- **Priority 1-2 exception:** >= 23/45 for targets in Priority 1 (MSS cold-to-hot conversion) or Priority 2 (Synthetic lethality in KRAS/APC/SMAD4 contexts) — these areas have high unmet need, justifying a lower evidence bar for deeper investigation

### Qualitative Gates (ALL must be met)
All of the following must be satisfied in addition to the quantitative threshold:

| Gate | Requirement |
|---|---|
| **Independent replication** | >= 2 independent research groups have published supporting data |
| **In vivo evidence** | >= 1 in vivo study (xenograft, PDX, syngeneic, or humanised mouse) |
| **No active advanced program** | No active Phase I or later clinical trial for this target in CRC |
| **Evidence quality** | Overall evidence rated yellow or green (not red) on the DEVIL protocol |

A target meeting the quantitative threshold but failing any qualitative gate should be classified as TIER 2 (WATCHING) with a note specifying which gate(s) failed.

---

## Evidence Strength Labels (DEVIL Verdict)

| Label | Definition | Action |
|---|---|---|
| **RED** | DISQUALIFYING — Evidence fails one or more DEVIL challenges with no plausible resolution. Examples: all data from a single cell line with known artefacts; MSI-H data being claimed for MSS; essential in normal tissue with no therapeutic window. | Classify as TIER 4. Do not write dossier. Document the disqualifying evidence. |
| **YELLOW** | MANAGEABLE — Evidence has identifiable weaknesses that could potentially be resolved with additional experiments or data. Examples: only 2 cell lines tested; no in vivo data yet but target biology is sound; limited normal tissue expression data. | Classify as TIER 2 or TIER 3. Flag specific gaps. Monitor for new publications that address the weakness. |
| **GREEN** | PASSES — Evidence survives all 5 DEVIL challenges. Multiple cell lines, in vivo confirmation, normal tissue check clean, immune status properly controlled, MSS/MSI distinction maintained. | Eligible for TIER 1 if quantitative score also meets threshold. Proceed to dossier. |

---

## Notion Dossier Template (10 Sections)

Every TIER 1 target receives a full dossier in the following structure:

| Section | Content |
|---|---|
| **1. Executive Summary** | 3-5 sentences. Target name, class (A-E), CRC subtype, key finding, recommendation. |
| **2. Target Biology** | Mechanism, pathway, CRC subtype context. What does this target do and why does it matter in CRC? |
| **3. CORA Score Breakdown** | Full 9-dimension table with individual scores, justifications, and evidence citations for each dimension. |
| **4. Evidence Table** | Structured table: Study (first author, year), Model system, Experimental approach, Key finding, DOI. |
| **5. Mechanistic Hypothesis** | ~200 words. The proposed mechanism by which modulating this target would benefit specific CRC patients. Must include the patient population hypothesis. |
| **6. Druggability Assessment** | Binding site status, existing tool compounds, modality options (small molecule, ADC, PROTAC, bispecific), structural data availability. |
| **7. Competitive Landscape** | Active programs (company, phase, modality). Patent filings. Conference disclosures. |
| **8. Open Questions** | What we do not know. What experiments would resolve uncertainty. What evidence would change the score. |
| **9. CORA's Recommendation** | One of: ADVANCE TO DOSSIER / MONITOR / DEPRIORITISE / NEEDS SPECIFIC DATA (specify). |
| **10. References** | Full reference list with DOIs. |
