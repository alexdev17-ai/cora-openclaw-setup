# DEVIL Methods -- Reference

*Detailed query patterns for falsification. Consult during Challenge execution.*

## DepMap Analysis (Challenge 1)
1. CRISPRGeneEffect.csv, filter Bowel lineage
2. Chronos < -0.5 = dependent
3. CRC-selective: >70% CRC AND <20% non-CRC = strong target
4. Pan-essential: >70% CRC AND >50% non-CRC = toxicity risk (RED)
5. Check if dependency correlates with specific mutation = SL pattern

## GTEx Analysis (Challenge 3)
GET https://gtexportal.org/api/v2/reference/geneSearch?geneId=[SYMBOL]&gencodeVersion=v39
GET https://gtexportal.org/api/v2/expression/medianGeneExpression?gencodeId=[ID]&datasetId=gtex_v10
Window = max(Colon TPM) / max(Liver, Heart_LV, Brain_Cortex, Whole_Blood, Kidney_Cortex TPM)
Ratio > 3: GREEN; 1-3: YELLOW; < 1: RED

GTEx vs HPA: mRNA high + protein low = post-transcriptional, flag discrepancy
mRNA low + protein high = stable protein, still druggable

## HPA Analysis (Challenge 7)
https://www.proteinatlas.org/{ENSEMBL_ID}.json
Cancer HIGH + Normal LOW = ideal (GREEN). Cancer HIGH + Normal HIGH = no window (RED).
Antibody: Enhanced > Supported > Approved > Uncertain. Never use Uncertain as primary evidence.

## STRING Analysis (Challenge 8)
https://string-db.org/api/json/interaction_partners?identifiers={GENE}&species=9606&required_score=700&limit=20
For each functional redundant: check GTEx (CRC expression) AND DepMap (CRC dependency)
Both = compensation likely, demand combination strategy. One only = theoretical concern.

## CRC Cell Line Panel (Challenge 1)
MSI-H: HCT116 (KRAS G13D), LoVo, DLD-1 (KRAS G13D), RKO, LS174T (KRAS G12D)
MSS: SW480 (KRAS G12V, APC-mut), HT29 (BRAF V600E, TP53-mut), SW620, Caco-2, Colo205
Syngeneic: CT26 (MSS/KRAS-mutant mouse), MC38 (MSI-H mouse)

## PubMed Counter-Evidence Templates

Negative results:
"[TARGET]" AND ("colorectal" OR "CRC") AND ("no effect" OR "failed" OR "negative" OR "dispensable")

Redundancy/bypass:
("[TARGET]" OR "[PATHWAY]") AND ("colorectal" OR "CRC") AND ("redundancy" OR "bypass" OR "compensation" OR "resistance")

Normal tissue toxicity:
"[TARGET]" AND ("normal tissue" OR "toxicity" OR "adverse") AND ("colon" OR "liver" OR "bone marrow")

Clinical failures:
("[TARGET] inhibitor" OR "[PATHWAY] inhibitor") AND ("colorectal") AND ("discontinued" OR "terminated" OR "lack of efficacy")

Replication failures:
"[TARGET]" AND ("could not reproduce" OR "failed to replicate" OR "contradictory") AND ("cancer")

Patient relevance:
"[TARGET]" AND ("colorectal" OR "CRC") AND ("TCGA" OR "patient" OR "mutation frequency") AND ("2020"[pdat]:"2026"[pdat])

Dependency:
"[TARGET]" AND ("colorectal" OR "CRC") AND ("CRISPR" OR "RNAi" OR "knockdown" OR "knockout" OR "dependency")
