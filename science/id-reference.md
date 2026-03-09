# CRC ID Reference

Quick-lookup for IDs required by CORA agents across multiple APIs.

## Gene IDs (Entrez + Ensembl)

| Gene | Entrez ID | Ensembl ID | UniProt | ChEMBL Target |
|------|-----------|------------|---------|---------------|
| KRAS | 3845 | ENSG00000133703 | P01116 | CHEMBL2189121 |
| BRAF | 673 | ENSG00000157764 | P15056 | CHEMBL5145 |
| TP53 | 7157 | ENSG00000141510 | P04637 | CHEMBL4096 |
| APC | 324 | ENSG00000134982 | P25054 | -- |
| PIK3CA | 5290 | ENSG00000121879 | P42336 | CHEMBL4005 |
| EGFR | 1956 | ENSG00000146648 | P00533 | CHEMBL203 |
| SMAD4 | 4089 | ENSG00000141646 | Q13315 | -- |
| ERBB2 | 2064 | ENSG00000141736 | P04626 | CHEMBL1824 |
| FBXW7 | 55294 | ENSG00000112242 | Q969H0 | -- |
| NRAS | 4893 | ENSG00000213281 | P01111 | CHEMBL3717 |
| PTEN | 5728 | ENSG00000171862 | P60484 | -- |
| MSH2 | 4436 | ENSG00000095002 | P43246 | -- |
| MLH1 | 4292 | ENSG00000076242 | P40692 | -- |

## CRC Disease IDs (EFO/MONDO)

| ID | Name | Targets | Use |
|---|---|---|---|
| MONDO_0005575 | colorectal cancer | 14,396 | Primary -- broadest, recommended default |
| EFO_0000365 | colorectal adenocarcinoma | 6,932 | Histological specificity |
| EFO_1001480 | metastatic colorectal cancer | -- | Drug filtering |
| EFO_1001951 | colorectal carcinoma | 12,237 | Alternative term |

## cBioPortal Study IDs

### Tier 1 -- Primary CRC datasets
| Study ID | Name | Samples |
|----------|------|---------|
| coadread_tcga_pan_can_atlas_2018 | CRC TCGA PanCancer Atlas | 534 |
| crc_msk_2017 | Metastatic CRC (MSK) | ~1000+ |
| coadread_dfci_2016 | CRC (DFCI) | ~600+ |
| coadread_genentech | CRC (Genentech) | ~70+ |

### Molecular Profile ID Pattern
{study_id}_{data_type}
- _mutations -- somatic mutations
- _gistic -- putative CNA from GISTIC
- _rna_seq_v2_mrna_median_Zscores -- expression z-scores
- _rppa -- RPPA protein expression

## GDC/TCGA Project IDs

| Project | Description | Cases |
|---------|-------------|-------|
| TCGA-COAD | Colon Adenocarcinoma | ~460 |
| TCGA-READ | Rectum Adenocarcinoma | ~170 |

## DepMap CRC Cell Lines (Bowel lineage)

| Cell Line | KRAS | BRAF | MSI | DepMap ID |
|-----------|------|------|-----|-----------|
| SW480 | G12V | WT | MSS | ACH-000957 |
| HT29 | WT | V600E | MSS | ACH-000552 |
| HCT116 | G13D | WT | MSI-H | ACH-000971 |
| LoVo | G13D | WT | MSI-H | ACH-000634 |
| DLD-1 | G13D | WT | MSI-H | ACH-000311 |
| SW620 | G12V | WT | MSS | ACH-000956 |
| Caco-2 | WT | WT | MSS | ACH-000233 |
| LS174T | G12D | WT | MSI-H | ACH-000580 |

## GTEx Tissue IDs (CRC-relevant)

| Tissue ID | Description |
|-----------|-------------|
| Colon_Sigmoid | Normal sigmoid colon |
| Colon_Transverse | Normal transverse colon |
| Liver | Hepatotoxicity risk |
| Whole_Blood | Haematological toxicity |
| Small_Intestine_Terminal_Ileum | GI context |
