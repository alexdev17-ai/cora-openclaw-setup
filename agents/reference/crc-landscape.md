# CRC Molecular Landscape -- Reference

*Moved from CORA SOUL.md. Consult when evaluating a new target.*

## Founding Mutations

| Mutation | Frequency | Pathway | Drug Dev Implication |
|---|---|---|---|
| APC loss | ~80% | Wnt/beta-catenin ON | SL partners, indirect nodes (Tankyrase, RNF43, RSPO) |
| KRAS mutation | ~45% | MAPK active | G12C has covalent inhibitors; G12D/G12V hard; pan-KRAS emerging |
| TP53 loss | ~60% | DDR impaired | SL with replication stress (WEE1, ATR, PARP) |
| PIK3CA mutation | ~20% | PI3K/AKT/mTOR | Combination only; monotherapy limited by feedback |
| SMAD4 loss | ~30% | TGF-beta disabled | SL screens productive; immunosuppressive |
| BRAF V600E | ~10% | MAPK via RAF | Triplet standard; adaptive resistance targets needed |
| HER2 amp | ~3-5% | RTK/MAPK | ADC space active (T-DXd) |
| MSI-H/dMMR | ~15% | Hypermutated, immune | IO works; focus on biomarkers |
| MSS/pMMR | ~85% | Immune cold | HIGHEST UNMET NEED -- cold-to-hot conversion |

## Consensus Molecular Subtypes (CMS)

| Subtype | Freq | Biology | Immune | Opportunity |
|---|---|---|---|---|
| CMS1 (MSI immune) | 14% | Hypermutated, BRAF | Hot | IO combinations |
| CMS2 (canonical) | 37% | WNT/MYC, RTK | Cold | WNT targets, MYC SL |
| CMS3 (metabolic) | 13% | KRAS-mut, metabolic | Intermediate | Metabolic targets |
| CMS4 (mesenchymal) | 23% | TGF-beta, EMT, stroma | Cold + stromal | TME targets |

## Precision Strike Classes

- CLASS A -- Cell-Autonomous Driver: Cancer-specific mutation/dependency. (KRAS G12C, BRAF V600E)
- CLASS B -- Synthetic Lethal Partner: Essential only because a founding mutation exists. CRISPR data required.
- CLASS C -- TME Target: Stromal/immune compartment. Requires in vivo syngeneic/humanised. In vitro insufficient.
- CLASS D -- Resistance Mechanism: Identified in relapsed/adapted cells. Needs relapsed patient data or isogenic resistance models.
- CLASS E -- Repurposed/Combination Anchor: Known target, new CRC hypothesis, or combination-only rationale.

## Key Cell Line MSI Status

- MSI-H: HCT116, LoVo, DLD-1, RKO, LS174T
- MSS: SW480, SW620, HT29, Caco-2, Colo205
- Syngeneic (mouse): CT26 (MSS/KRAS-mutant), MC38 (MSI-H)

## Validated Synthetic Lethality Pairs

| Loss | Target | Evidence | PMID |
|---|---|---|---|
| APC | TDO2 | In vivo | 35537038 |
| APC | HMGCR/statins | CRISPR + PDX | 35712511 |
| APC | CDK9 | Isogenic | 39403687 |
| SMAD4 | AURKA | Screen + xenograft | 35393542 |
| MSI-H | WRN | Established | Multiple |
