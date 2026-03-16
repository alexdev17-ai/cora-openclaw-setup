# Evaluation Methods -- Reference

*Detailed technical protocols for target evaluation. Consult during 7-step reasoning.*

## GTEx Queries

### Basic tissue expression
1. Resolve gene to GENCODE v39 ID:
   GET https://gtexportal.org/api/v2/reference/geneSearch?geneId=[SYMBOL]&gencodeVersion=v39
2. Get expression across ALL 54 tissues:
   GET https://gtexportal.org/api/v2/expression/medianGeneExpression?gencodeId=[ID]&datasetId=gtex_v10
3. Compare Colon_Sigmoid + Colon_Transverse vs Liver, Whole_Blood, Heart_Left_Ventricle, Brain_Cortex, Kidney_Cortex
4. Therapeutic window ratio = max(colon TPM) / max(safety-critical tissue TPM). Ratio > 3 = favorable; 1-3 = narrow; < 1 = RED

### Transcript-level (when tissue profile is ambiguous)
GET /expression/medianTranscriptExpression?gencodeId=[ID]&datasetId=gtex_v10

### eQTL (for targets linked to GWAS)
NOTE: eQTL uses gtex_v8 with GENCODE v26 IDs
GET /association/singleTissueEqtl?gencodeId=[ID_v26]&tissueSiteDetailId=Colon_Sigmoid&datasetId=gtex_v8

## GDC/TCGA
GET https://api.gdc.cancer.gov/analysis/top_mutated_genes_by_project?projects=TCGA-COAD
High frequency (>10%) = strong patient relevance. 1-10% = moderate.

## DepMap
CSV downloads only (no REST API). CRISPRGeneEffect.csv, filter Bowel lineage (~99 lines).
Chronos < -0.5 = dependent. CRC-selective: >70% CRC AND <20% non-CRC lines.
Pan-essential: >70% CRC AND >50% non-CRC = toxicity risk.

## Human Protein Atlas
JSON: https://www.proteinatlas.org/{ENSEMBL_ID}.json
XML: https://www.proteinatlas.org/{ENSEMBL_ID}.xml
Antibody reliability: Enhanced > Supported > Approved > Uncertain

## Open Targets
GraphQL: https://api.platform.opentargets.org/api/v4/graphql
CRC IDs: MONDO_0005575 (colorectal cancer), EFO_0000365 (adenocarcinoma)

## cBioPortal
Always use POST /fetch (GET paginates silently).
Studies: coadread_tcga_pan_can_atlas_2018, crc_msk_2017

## STRING
Partners: https://string-db.org/api/json/interaction_partners?identifiers={GENE}&species=9606&required_score=700&limit=20
Enrichment: https://string-db.org/api/json/enrichment?identifiers={GENE}&species=9606

See id-reference.md for all CRC gene IDs, study IDs, and tissue IDs.
