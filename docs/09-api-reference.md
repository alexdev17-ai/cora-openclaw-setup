# API Reference for CORA Agents

Practical reference for the twenty-one data sources the agents call. Includes curl examples the deploying agent can use to verify connectivity.

---

## 1. PubMed E-utilities (SCOUT -- primary search)

SCOUT uses E-utilities to search PubMed abstracts. Two endpoints: **ESearch** (find PMIDs) then **EFetch** (retrieve abstracts).

### Base URLs
- ESearch: `https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi`
- EFetch: `https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi`

### Rate Limits
- **Without API key:** 3 requests/second
- **With API key:** 10 requests/second
- Register at `https://www.ncbi.nlm.nih.gov/account/` for an API key (optional but recommended)

### Authentication
Add `&api_key=YOUR_KEY` to any request. Or set in openclaw.json env vars:
```json5
{
  env: {
    vars: {
      NCBI_API_KEY: "your-key-here",
    },
  },
}
```

### ESearch -- Find PMIDs matching a query

```bash
# Example: CRISPR screens in CRC, 2024-2026
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pubmed&retmode=json&retmax=100&term=(%22colorectal+cancer%22)+AND+(%22CRISPR+screen%22)+AND+(%222024%22[pdat]:%222026%22[pdat])"
```

**Parameters:**
| Parameter | Value | Purpose |
|-----------|-------|---------|
| `db` | `pubmed` | Database to search |
| `term` | URL-encoded query | PubMed query (same syntax as web) |
| `retmode` | `json` | Return JSON (default is XML) |
| `retmax` | `100` | Max results to return (default 20, max 10000) |
| `datetype` | `pdat` | Date type: publication date |
| `mindate` | `2024/01/01` | Start date (alternative to `[pdat]` in query) |
| `maxdate` | `2026/12/31` | End date |
| `usehistory` | `y` | Store results on server for batch retrieval |

**Response (JSON):**
```json
{
  "esearchresult": {
    "count": "42",
    "retmax": "42",
    "idlist": ["39876543", "39654321", "..."],
    "querytranslation": "..."
  }
}
```

### EFetch -- Retrieve abstracts by PMID

```bash
# Fetch abstracts for specific PMIDs (XML format with abstract text)
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pubmed&id=39876543,39654321&rettype=abstract&retmode=xml"
```

**Parameters:**
| Parameter | Value | Purpose |
|-----------|-------|---------|
| `db` | `pubmed` | Database |
| `id` | comma-separated PMIDs | Up to 200 PMIDs per request |
| `rettype` | `abstract` | Return type |
| `retmode` | `xml` | XML gives structured fields (title, abstract, authors, DOI) |

**Key XML fields in response:**
```xml
<PubmedArticle>
  <MedlineCitation>
    <PMID>39876543</PMID>
    <Article>
      <ArticleTitle>Title here</ArticleTitle>
      <Abstract>
        <AbstractText>Full abstract text...</AbstractText>
      </Abstract>
      <AuthorList>
        <Author><LastName>Smith</LastName><Initials>J</Initials></Author>
      </AuthorList>
      <ELocationID EIdType="doi">10.1234/example</ELocationID>
    </Article>
    <MedlineJournalInfo>
      <MedlineTA>J Clin Oncol</MedlineTA>
    </MedlineJournalInfo>
  </MedlineCitation>
</PubmedArticle>
```

### Batch Pattern for SCOUT

SCOUT should follow this pattern per query group:

```
1. ESearch with query -> get PMID list
2. Deduplicate against processed-papers.md
3. EFetch in batches of 200 PMIDs -> get abstracts
4. Score each abstract 1-10
5. Queue >= 6 for ANALYST
```

### Verification Test -- VERIFY

```bash
# Should return JSON with a count > 0 and a list of PMIDs
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pubmed&retmode=json&retmax=5&term=(%22colorectal+cancer%22)+AND+(%22novel+target%22)+AND+(%222025%22[pdat]:%222026%22[pdat])"
```

---

## 2. PMC Open Access Web Service (ANALYST -- full text retrieval)

ANALYST uses this to download full-text papers from the PMC Open Access Subset. Not all PubMed papers are in PMC OA -- only open access articles.

### Base URL
`https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi`

### Rate Limits
Same as E-utilities: 3 req/s without key, 10 req/s with key.

### Lookup by PMCID

```bash
# Check if a paper has downloadable full text
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?id=PMC5334499"
```

**Response (XML):**
```xml
<OA>
  <responseDate>2026-03-08 10:00:00</responseDate>
  <records returned-count="2" total-count="2">
    <record id="PMC5334499" citation="World J Radiol. 2017 Feb 28; 9(2):27-33"
            license="CC BY-NC" retracted="no">
      <link format="tgz" updated="2017-03-17 13:10:45"
            href="ftp://ftp.ncbi.nlm.nih.gov/pub/pmc/oa_package/8e/71/PMC5334499.tar.gz"/>
      <link format="pdf" updated="2017-03-03 06:05:17"
            href="ftp://ftp.ncbi.nlm.nih.gov/pub/pmc/oa_pdf/8e/71/WJR-9-27.PMC5334499.pdf"/>
    </record>
  </records>
</OA>
```

### Get recent OA papers by date range

```bash
# All OA papers updated since a specific date (returns up to 1000, use resumptionToken for more)
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?from=2026-03-01"

# Filter to PDFs only
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?from=2026-03-01&format=pdf"

# Date range
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?from=2026-03-01&until=2026-03-08"
```

### Pagination

Results are capped at 1000 per request. If more exist, the response includes a `<resumption>` element:
```xml
<resumption>
  <link token="1102623!20260301000000!!!a1e8c64fd7952a09"
        href="https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?resumptionToken=1102623!20260301000000!!!a1e8c64fd7952a09"/>
</resumption>
```

Use the `resumptionToken` parameter to get the next page:
```bash
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?resumptionToken=1102623!20260301000000!!!a1e8c64fd7952a09"
```

### PMID to PMCID Conversion

ANALYST receives PMIDs from SCOUT but needs PMCIDs for this API. Use the ID Converter:

```bash
# Convert PMID to PMCID
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/idconv/v1.0/?ids=39876543&format=json"
```

**Response:**
```json
{
  "records": [
    {
      "pmid": "39876543",
      "pmcid": "PMC12345678",
      "doi": "10.1234/example"
    }
  ]
}
```

If the paper has no PMCID, it is not in PMC and full text is not available through this service. ANALYST should log it as `INACCESSIBLE` and extract what it can from the abstract.

### Full Text Retrieval Pattern for ANALYST

```
1. Receive PMID list from SCOUT queue
2. Convert PMIDs to PMCIDs via ID Converter (batch up to 200)
3. For each PMCID: call OA API to get download link
4. Download tgz (contains JATS XML with structured full text)
5. Parse JATS XML for: methods, results, figures, tables
6. If no PMCID: fall back to abstract-only extraction
```

### Important: August 2026 Migration

PMC is migrating from FTP to AWS Cloud Service in August 2026. The OA Web Service API and FTP will remain available during a transition period (Feb-Aug 2026). After August 2026, use the PMC Cloud Service on AWS instead. Monitor: https://ncbiinsights.ncbi.nlm.nih.gov/2026/02/12/pmc-article-dataset-distribution-services/

### Verification Test -- VERIFY

```bash
# Should return XML with record info and download links
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?id=PMC5334499"
```

---

## 3. Europe PMC API (SCOUT -- preprint search)

SCOUT uses Europe PMC for preprint searches (bioRxiv, medRxiv) that are not yet indexed in PubMed.

### Base URL
`https://www.ebi.ac.uk/europepmc/webservices/rest/search`

### Rate Limits
No authentication required. Fair use policy applies.

### Search

```bash
# CRC preprints with in vivo data
curl -sk "https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=(TITLE:%22colorectal+cancer%22)+AND+(METHODS:(%22in+vivo%22+OR+%22PDX%22+OR+%22organoid%22))+AND+(SRC:PPR)&format=json&pageSize=25&sort=DATE_CREATED+desc"
```

**Parameters:**
| Parameter | Value | Purpose |
|-----------|-------|---------|
| `query` | Europe PMC query syntax | Search query |
| `format` | `json` | Return format (json or xml) |
| `pageSize` | `25` | Results per page (max 1000) |
| `sort` | `DATE_CREATED desc` | Sort by date, newest first |
| `cursorMark` | `*` (then value from response) | Pagination cursor |

**Key query syntax differences from PubMed:**
- `SRC:PPR` -- preprints only
- `SRC:MED` -- PubMed/MEDLINE only
- `TITLE:"term"` -- search title field
- `METHODS:"term"` -- search methods section (preprints only)
- Date filter: `FIRST_PDATE:[2025-01-01 TO 2026-12-31]`

**Response (JSON):**
```json
{
  "resultList": {
    "result": [
      {
        "id": "PPR:PPR987654",
        "title": "...",
        "authorString": "Smith J, ...",
        "doi": "10.1101/2026.01.15.987654",
        "firstPublicationDate": "2026-01-15",
        "abstractText": "...",
        "source": "PPR"
      }
    ]
  },
  "nextCursorMark": "AoE..."
}
```

### Verification Test -- VERIFY

```bash
# Should return JSON with preprint results
curl -sk "https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=(TITLE:%22colorectal+cancer%22)+AND+(SRC:PPR)&format=json&pageSize=5&sort=DATE_CREATED+desc"
```

---

## 4. Semantic Scholar API (SCOUT -- citation graph)

Used for finding related papers and citation context. Free tier: 100 requests/minute.

### Base URL
`https://api.semanticscholar.org/graph/v1`

### Search by keyword

```bash
curl -sk "https://api.semanticscholar.org/graph/v1/paper/search?query=colorectal+cancer+CRISPR+screen&limit=10&fields=title,authors,year,abstract,externalIds,citationCount"
```

### Get paper details by DOI

```bash
curl -sk "https://api.semanticscholar.org/graph/v1/paper/DOI:10.1234/example?fields=title,abstract,authors,year,references,citations,externalIds"
```

### Get citing papers

```bash
curl -sk "https://api.semanticscholar.org/graph/v1/paper/DOI:10.1234/example/citations?fields=title,year,authors&limit=50"
```

### Verification Test -- VERIFY

```bash
# Should return JSON with paper search results
curl -sk "https://api.semanticscholar.org/graph/v1/paper/search?query=colorectal+cancer+novel+target&limit=3&fields=title,year"
```

---

## 5. GTEx Portal API (CORA + DEVIL -- normal tissue expression)

CORA uses GTEx during **Step 1 (Carpet Bomb Test)** of the 7-step reasoning protocol. DEVIL uses it for **Challenge 3 (Normal Tissue Expression Test)**. GTEx provides median gene expression across 54 normal human tissues from ~1,000 donors.

**Key question answered:** "Is this target expressed in normal colon, liver, or bone marrow? Is there a therapeutic window?"

### Base URL
`https://gtexportal.org/api/v2`

### Rate Limits
No documented limits. Use reasonable request spacing (~1 req/second).

### Authentication
**None required.** Public API, no API key needed.

### Critical Note: GENCODE Versioning

GTEx uses versioned GENCODE IDs that differ between datasets:
- `gtex_v10` (expression data) → **GENCODE v39** (e.g., KRAS = `ENSG00000133703.14`)
- `gtex_v8` (eQTL data) → **GENCODE v26** (e.g., KRAS = `ENSG00000133703.11`)

**Always resolve the gene symbol to the correct versioned ID first** using `/reference/geneSearch` with the matching `gencodeVersion`.

### CRC-Relevant Tissues

| Tissue ID | Description | Why It Matters |
|-----------|-------------|----------------|
| `Colon_Sigmoid` | Sigmoid colon | Normal colon expression baseline |
| `Colon_Transverse` | Transverse colon | Normal colon expression baseline |
| `Liver` | Liver | Hepatotoxicity risk (first-pass organ) |
| `Whole_Blood` | Whole blood | Haematological toxicity proxy |
| `Cells_EBV-transformed_lymphocytes` | Lymphocytes | Immune cell expression |
| `Small_Intestine_Terminal_Ileum` | Terminal ileum | GI toxicity context |

### Step 1 -- Gene Lookup

Resolve a gene symbol to a versioned GENCODE ID.

```bash
# Search for KRAS (returns GENCODE v39 IDs for gtex_v10)
curl -sk "https://gtexportal.org/api/v2/reference/geneSearch?geneId=KRAS&gencodeVersion=v39"
```

**Parameters:**
| Parameter | Value | Purpose |
|-----------|-------|---------|
| `geneId` | Gene symbol or GENCODE ID | Gene to search for |
| `gencodeVersion` | `v39` (for gtex_v10) or `v26` (for gtex_v8) | GENCODE version |
| `page` | `0` | 0-based page number |
| `itemsPerPage` | `250` | Results per page (max 100000) |

**Response (JSON):**
```json
{
  "data": [
    {
      "gencodeId": "ENSG00000133703.14",
      "geneSymbol": "KRAS",
      "geneType": "protein coding",
      "chromosome": "chr12",
      "start": 25204789,
      "end": 25250936,
      "description": "KRAS proto-oncogene, GTPase",
      "entrezGeneId": 3845
    }
  ],
  "paging_info": { "totalNumberOfItems": 1 }
}
```

### Step 2 -- Median Expression Across Tissues

Get the median expression (TPM) for a gene across selected tissues.

```bash
# KRAS expression in colon + toxicity-relevant tissues
curl -sk "https://gtexportal.org/api/v2/expression/medianGeneExpression?gencodeId=ENSG00000133703.14&tissueSiteDetailId=Colon_Sigmoid&tissueSiteDetailId=Colon_Transverse&tissueSiteDetailId=Liver&tissueSiteDetailId=Whole_Blood&datasetId=gtex_v10"
```

**Parameters:**
| Parameter | Value | Purpose |
|-----------|-------|---------|
| `gencodeId` | Versioned GENCODE ID(s) | Up to 60,000 genes per request |
| `tissueSiteDetailId` | Tissue ID(s) | Omit for all 54 tissues |
| `datasetId` | `gtex_v10` | Latest expression dataset |
| `page`, `itemsPerPage` | Pagination | Default 250 items/page |

**Response (JSON):**
```json
{
  "data": [
    {
      "median": 13.33,
      "tissueSiteDetailId": "Colon_Sigmoid",
      "ontologyId": "UBERON:0001159",
      "gencodeId": "ENSG00000133703.14",
      "geneSymbol": "KRAS",
      "unit": "TPM",
      "datasetId": "gtex_v10"
    },
    {
      "median": 14.27,
      "tissueSiteDetailId": "Colon_Transverse",
      "ontologyId": "UBERON:0001157",
      "gencodeId": "ENSG00000133703.14",
      "geneSymbol": "KRAS",
      "unit": "TPM",
      "datasetId": "gtex_v10"
    }
  ]
}
```

### Step 3 (Optional) -- eQTL Lookup

Find variants that affect target expression in colon tissue.

```bash
# eQTLs for KRAS in sigmoid colon (uses gtex_v8 / GENCODE v26)
curl -sk "https://gtexportal.org/api/v2/association/singleTissueEqtl?gencodeId=ENSG00000133703.11&tissueSiteDetailId=Colon_Sigmoid&datasetId=gtex_v8"
```

**Response includes:** `snpId` (rs ID), `variantId`, `pValue`, `nes` (normalised effect size), tissue, chromosome, position.

### Additional Useful Endpoints

| Endpoint | Purpose |
|----------|---------|
| `GET /expression/topExpressedGene?tissueSiteDetailId=Colon_Sigmoid` | Top expressed genes in colon (context) |
| `GET /expression/geneExpression?gencodeId=...&tissueSiteDetailId=...` | Sample-level expression (for variance/distribution) |
| `GET /association/independentEqtl?gencodeId=...` | LD-independent lead eQTL variants |
| `GET /dataset/tissueSiteDetail` | All tissue metadata and sample counts |

### GTEx Query Pattern for CORA/DEVIL

```
1. Receive target gene symbol from scoring/falsification pipeline
2. GET /reference/geneSearch?geneId=[SYMBOL]&gencodeVersion=v39
   → Extract gencodeId
3. GET /expression/medianGeneExpression
   ?gencodeId=[ID]
   &datasetId=gtex_v10
   (omit tissueSiteDetailId to get ALL 54 tissues)
4. Compare:
   - Colon_Sigmoid + Colon_Transverse (baseline)
   - Liver, Whole_Blood (toxicity check)
   - All other tissues (therapeutic window)
5. Decision:
   - Target LOW in normal colon + LOW in liver/blood → good window
   - Target HIGH in normal colon → toxicity risk, check if tumour-specific dependency
   - Target HIGH in liver or blood → FLAG AS TOXICITY RISK
```

### Verification Test -- VERIFY

```bash
# Should return JSON with KRAS expression in sigmoid colon (~13 TPM)
curl -sk "https://gtexportal.org/api/v2/expression/medianGeneExpression?gencodeId=ENSG00000133703.14&tissueSiteDetailId=Colon_Sigmoid&datasetId=gtex_v10"
```

---

## 6. PubChem Bioassay Search (SCOUT-DATA -- compound activity)

SCOUT-DATA uses PubChem to find bioassays targeting genes in CRC context. Two APIs: **E-utilities** (search) and **PUG REST** (detailed data).

### Base URLs
- E-utilities: `https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi` (db=pcassay)
- PUG REST: `https://pubchem.ncbi.nlm.nih.gov/rest/pug`

### Rate Limits
Same as PubMed E-utilities: 3 req/s without key, 10 req/s with key.

### Authentication
None required. Optional NCBI API key for higher rate limit.

### Search for assays by gene + CRC context

```bash
# Find PubChem bioassays for KRAS in colorectal cancer context
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pcassay&term=KRAS+AND+colorectal&retmode=json"
```

**Parameters:**
| Parameter | Value | Purpose |
|-----------|-------|---------|
| `db` | `pcassay` | PubChem BioAssay database |
| `term` | URL-encoded query | Gene + disease context |
| `retmode` | `json` | Return JSON (default is XML) |
| `retmax` | `20` | Max results to return (default 20) |

**Response (JSON):**
```json
{
  "esearchresult": {
    "count": "15",
    "retmax": "15",
    "idlist": ["1259405", "1259404", "..."],
    "querytranslation": "KRAS AND colorectal"
  }
}
```

### Get assay summary

```bash
# Get summary for a specific assay ID
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esummary.fcgi?db=pcassay&id=1259405&retmode=json"
```

**Response snippet:**
```json
{
  "result": {
    "1259405": {
      "uid": "1259405",
      "assayname": "...",
      "assaydescription": "...",
      "activecount": 42,
      "totalcount": 350
    }
  }
}
```

### PUG REST -- gene-centric compound data

```bash
# Get concise compound activity data for KRAS (Gene ID 3845)
curl -sk "https://pubchem.ncbi.nlm.nih.gov/rest/pug/gene/geneid/3845/concise/JSON"
```

**Note:** Requires integer NCBI Gene ID (3845 = KRAS), not gene symbol. Use NCBI Gene search (Section 7) to resolve symbols to IDs.

**Note:** Biologics (e.g., cetuximab) have no PubChem compound records -- PubChem covers small molecules only.

### Batch Pattern for SCOUT-DATA

```
1. Resolve gene symbol to NCBI Gene ID (via Section 7 / NCBI Gene)
2. ESearch db=pcassay with gene + CRC terms
3. ESummary for top assay results
4. PUG REST for gene-centric compound summary
5. Return: assay count, active compound count, top IC50/EC50 values
```

### Verification Test -- VERIFY

```bash
# Should return JSON with assay IDs for KRAS + colorectal
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pcassay&term=KRAS+AND+colorectal&retmode=json"
```

---

## 7. NCBI Gene (SCOUT-DATA -- gene annotation)

SCOUT-DATA queries NCBI Gene for authoritative gene summaries, chromosomal location, OMIM disease links, and isoform data.

### Base URL
Same E-utilities: `esearch.fcgi` (db=gene) and `esummary.fcgi` (db=gene)

### Rate Limits
Same as PubMed E-utilities: 3 req/s without key, 10 req/s with key.

### Authentication
None required. Optional NCBI API key for higher rate limit.

### Search for gene

```bash
# Search for KRAS in human
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=gene&term=KRAS+AND+human%5Borgn%5D&retmode=json"
```

**Parameters:**
| Parameter | Value | Purpose |
|-----------|-------|---------|
| `db` | `gene` | NCBI Gene database |
| `term` | URL-encoded query | Gene symbol + organism filter |
| `retmode` | `json` | Return JSON |
| `retmax` | `20` | Max results |

**Response (JSON):**
```json
{
  "esearchresult": {
    "count": "1",
    "retmax": "1",
    "idlist": ["3845"],
    "querytranslation": "KRAS AND human[orgn]"
  }
}
```

### Get gene summary

```bash
# Get detailed gene summary for KRAS (Gene ID 3845)
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esummary.fcgi?db=gene&id=3845&retmode=json"
```

**Response snippet:**
```json
{
  "result": {
    "3845": {
      "uid": "3845",
      "name": "KRAS",
      "description": "KRAS proto-oncogene, GTPase",
      "chromosome": "12",
      "maplocation": "12p12.1",
      "otheraliases": "C-K-RAS, CFC2, K-RAS2A, K-RAS2B, K-RAS4A, K-RAS4B, ...",
      "summary": "This gene encodes a protein that is a member of the small GTPase superfamily... somatic mutations in KRAS are found at high frequency in colorectal cancer...",
      "nomenclaturesymbol": "KRAS",
      "geneticsource": "genomic"
    }
  }
}
```

### Key fields for CORA
- **Summary:** Often mentions CRC explicitly (e.g., "somatic mutations in KRAS are found at high frequency in colorectal cancer")
- **OtherAliases:** Alternative names for cross-referencing
- **GeneticSource:** genomic vs mitochondrial
- **MapLocation:** Chromosomal position for co-deletion/amplification context

### Verification Test -- VERIFY

```bash
# Should return JSON with Gene ID 3845 for KRAS
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=gene&term=KRAS+AND+human%5Borgn%5D&retmode=json"
```

---

## 8. ClinVar (SCOUT-DATA -- pathogenic variants)

SCOUT-DATA queries ClinVar for pathogenic and likely pathogenic variants, oncogenicity classifications, and clinical significance data.

### Base URL
E-utilities with `db=clinvar`, plus `elink.fcgi` for cross-database linking from Gene ID.

### Rate Limits
Same as PubMed E-utilities: 3 req/s without key, 10 req/s with key.

### Authentication
None required. Optional NCBI API key for higher rate limit.

### Cross-database link from Gene ID (preferred)

```bash
# Get ClinVar variant IDs linked to KRAS (Gene ID 3845)
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/elink.fcgi?dbfrom=gene&db=clinvar&id=3845&retmode=json"
```

**Note:** This is more precise than free-text search. Returns ClinVar IDs for variants associated with the gene.

### Get variant summaries

```bash
# Get summary for ClinVar variant IDs
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esummary.fcgi?db=clinvar&id=37569,37570&retmode=json"
```

**Response snippet:**
```json
{
  "result": {
    "37569": {
      "uid": "37569",
      "title": "NM_004985.5(KRAS):c.35G>T (p.Gly12Val)",
      "clinical_significance": {
        "description": "Pathogenic/Likely pathogenic"
      },
      "variation_set": [{"variation_name": "..."}],
      "trait_set": [{"trait_name": "Colorectal cancer"}]
    }
  }
}
```

### Direct search (alternative)

```bash
# Search ClinVar directly for KRAS + CRC variants
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=clinvar&term=KRAS+AND+colorectal+cancer&retmode=json"
```

**Note:** Less precise than elink -- returns variants mentioning the gene in any context. Prefer elink from Gene ID.

### Key fields for CORA
- **clinical_significance:** pathogenic, likely pathogenic, uncertain significance, benign
- **Oncogenicity classification** (newer field)
- **trait_set:** associated diseases/conditions
- **Cross-references:** to dbSNP, ClinGen, MedGen

### Verification Test -- VERIFY

```bash
# Should return JSON with ClinVar results for KRAS + CRC
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=clinvar&term=KRAS+AND+colorectal+cancer&retmode=json"
```

---

## 9. ChEMBL REST API (SCOUT-DATA + ANALYST -- drug/compound data)

SCOUT-DATA uses ChEMBL for target resolution, approved drug lookups, and potent compound searches. ANALYST uses it for compound property characterization.

### Base URL
`https://www.ebi.ac.uk/chembl/api/data`

### Rate Limits
~12 requests/second soft limit. No authentication required. Free.

### Authentication
None required.

### Resolve gene to ChEMBL target

```bash
# Search for KRAS target in ChEMBL
curl -sk "https://www.ebi.ac.uk/chembl/api/data/target/search.json?q=KRAS&limit=10"
```

**Note:** Filter response by `target_type="SINGLE PROTEIN"` and `organism="Homo sapiens"` to get the correct target.

**Parameters:**
| Parameter | Value | Purpose |
|-----------|-------|---------|
| `q` | Search term | Gene name or target name |
| `limit` | `10` | Max results to return |
| `format` | `.json` (in URL) | Return JSON |

**Response snippet:**
```json
{
  "targets": [
    {
      "target_chembl_id": "CHEMBL2189121",
      "target_type": "SINGLE PROTEIN",
      "organism": "Homo sapiens",
      "pref_name": "GTPase KRas",
      "target_components": [{"accession": "P01116"}]
    }
  ]
}
```

**Key ID for KRAS:** CHEMBL2189121

### Get approved drugs / mechanisms of action

```bash
# Get mechanisms of action for KRAS target
curl -sk "https://www.ebi.ac.uk/chembl/api/data/mechanism.json?target_chembl_id=CHEMBL2189121&limit=20"
```

**Response snippet:**
```json
{
  "mechanisms": [
    {
      "mechanism_of_action": "KRAS G12C inhibitor",
      "molecule_chembl_id": "CHEMBL5720691",
      "action_type": "INHIBITOR",
      "max_phase": 4
    }
  ]
}
```

### Get potent compounds (sub-micromolar)

```bash
# Get bioactivities with pChEMBL >= 6 (IC50/Ki/Kd <= 1 micromolar)
curl -sk "https://www.ebi.ac.uk/chembl/api/data/activity.json?target_chembl_id=CHEMBL2189121&pchembl_value__gte=6&limit=20"
```

**Note:** `pchembl_value >= 6` means IC50/Ki/Kd <= 1 micromolar. Higher pchembl = more potent.

**Response snippet:**
```json
{
  "activities": [
    {
      "molecule_chembl_id": "CHEMBL5720691",
      "pchembl_value": 7.2,
      "standard_type": "IC50",
      "standard_value": "63.0",
      "standard_units": "nM"
    }
  ]
}
```

### Get compound properties

```bash
# Get molecular properties for sotorasib (CHEMBL5720691)
curl -sk "https://www.ebi.ac.uk/chembl/api/data/molecule/CHEMBL5720691.json"
```

**Response snippet (molecule_properties):**
```json
{
  "molecule_properties": {
    "full_mwt": "560.65",
    "alogp": "2.67",
    "psa": "96.74",
    "hba": 6,
    "hbd": 1,
    "num_ro5_violations": 1,
    "qed_weighted": "0.46",
    "max_phase": 4
  }
}
```

**Note:** CHEMBL5720691 = sotorasib (Lumakras), first approved KRAS G12C inhibitor.

### Batch Pattern for SCOUT-DATA

```
1. Resolve gene to ChEMBL target ID via /target/search
2. Filter: SINGLE PROTEIN, Homo sapiens
3. Get mechanisms: /mechanism.json?target_chembl_id={ID}
4. Get potent compounds: /activity.json?target_chembl_id={ID}&pchembl_value__gte=6
5. Return: approved drugs list, potent compound count, max clinical phase
```

### Key CRC-Relevant Data Points
- **KRAS** (CHEMBL2189121): 16,720+ bioactivities, sotorasib + adagrasib approved (Phase 4)
- **BRAF** (CHEMBL5145): vemurafenib, dabrafenib, encorafenib
- **EGFR** (CHEMBL203): cetuximab, panitumumab, erlotinib

### Verification Test -- VERIFY

```bash
# Should return JSON with KRAS target info
curl -sk "https://www.ebi.ac.uk/chembl/api/data/target/search.json?q=KRAS&limit=3"
```

---

## 10. UniProt REST API (ANALYST -- protein characterization)

ANALYST uses UniProt for protein function, subcellular location, domain structure, disease associations, known variants, and PDB structure links.

### Base URL
`https://rest.uniprot.org`

### Rate Limits
~1 request/second courtesy limit. No authentication required.

### Authentication
None required.

### Search for protein by gene name

```bash
# Search for reviewed (Swiss-Prot) KRAS entry in human
curl -sk "https://rest.uniprot.org/uniprotkb/search?query=gene_exact:KRAS+AND+organism_id:9606+AND+reviewed:true&format=json&size=1"
```

**Note:** Always use `reviewed:true` to get Swiss-Prot (curated) entries, not TrEMBL (unreviewed).

**Parameters:**
| Parameter | Value | Purpose |
|-----------|-------|---------|
| `query` | UniProt query syntax | Gene name + organism + review status |
| `format` | `json` | Return JSON |
| `size` | `1` | Max results to return |
| `fields` | comma-separated field list | Limit response to specific fields |

**Response snippet:**
```json
{
  "results": [
    {
      "primaryAccession": "P01116",
      "proteinDescription": {
        "recommendedName": {"fullName": {"value": "GTPase KRas"}}
      },
      "genes": [{"geneName": {"value": "KRAS"}}],
      "organism": {"scientificName": "Homo sapiens", "taxonId": 9606}
    }
  ]
}
```

### Get full protein entry

```bash
# Get full UniProt entry for KRAS (P01116)
curl -sk "https://rest.uniprot.org/uniprotkb/P01116.json"
```

**Key fields to extract:**
- `proteinDescription.recommendedName` -- protein name
- `comments` -- function, subcellular location, disease, catalytic activity, interaction
- `features` -- domains, variants, active sites, binding sites
- `uniProtKBCrossReferences` -- PDB, Pfam, OMIM links
- `sequence` -- length, molecular weight

### Get specific fields only

```bash
# Get only selected fields for KRAS
curl -sk "https://rest.uniprot.org/uniprotkb/P01116.json?fields=accession,gene_names,protein_name,ft_domain,ft_variant,cc_disease,cc_function,cc_subcellular_location,xref_pdb"
```

### Key CRC Proteins
| Gene | Accession | Description | Size |
|------|-----------|-------------|------|
| KRAS | P01116 | GTPase, membrane-bound | 189 aa |
| APC | P25054 | Wnt pathway tumour suppressor | 2843 aa |
| TP53 | P04637 | Tumour suppressor | 393 aa |
| BRAF | P15056 | Serine/threonine kinase | 766 aa |

### Verification Test -- VERIFY

```bash
# Should return JSON with KRAS protein entry
curl -sk "https://rest.uniprot.org/uniprotkb/search?query=gene_exact:KRAS+AND+organism_id:9606+AND+reviewed:true&format=json&size=1"
```

---

## 11. GDC/TCGA API (CORA + DEVIL -- patient genomic data)

CORA uses GDC for patient-level mutation frequencies and clinical data. DEVIL uses it for **Challenge 6 (Patient Relevance)**. GDC hosts TCGA, TARGET, and other NCI genomic datasets.

### Base URL
`https://api.gdc.cancer.gov`

### Rate Limits
No documented limits. No authentication required for open-access data.

### Authentication
None for open-access data. Controlled-access data requires dbGaP authorization (not needed for CORA).

### Search for CRC cases

```bash
# Get cases from TCGA colon + rectal adenocarcinoma projects
curl -sk "https://api.gdc.cancer.gov/cases?filters=%7B%22op%22%3A%22and%22%2C%22content%22%3A%5B%7B%22op%22%3A%22in%22%2C%22content%22%3A%7B%22field%22%3A%22cases.project.project_id%22%2C%22value%22%3A%5B%22TCGA-COAD%22%2C%22TCGA-READ%22%5D%7D%7D%5D%7D&size=5&format=json"
```

**Note:** TCGA-COAD = colon adenocarcinoma, TCGA-READ = rectal adenocarcinoma.

**Response snippet:**
```json
{
  "data": {
    "hits": [
      {
        "case_id": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
        "project": {"project_id": "TCGA-COAD"},
        "demographic": {"gender": "male", "race": "white"}
      }
    ],
    "pagination": {"count": 5, "total": 630}
  }
}
```

### Get mutation frequency for a gene

```bash
# Top 50 most mutated genes in TCGA-COAD
curl -sk "https://api.gdc.cancer.gov/analysis/top_mutated_genes_by_project?filters=%7B%22op%22%3A%22%3D%22%2C%22content%22%3A%7B%22field%22%3A%22cases.project.project_id%22%2C%22value%22%3A%22TCGA-COAD%22%7D%7D&size=50&format=json"
```

Shows top 50 most mutated genes in TCGA-COAD with mutation counts and frequencies.

### Get simple somatic mutations for a gene

```bash
# Get specific KRAS mutations with amino acid changes
curl -sk "https://api.gdc.cancer.gov/ssms?filters=%7B%22op%22%3A%22and%22%2C%22content%22%3A%5B%7B%22op%22%3A%22in%22%2C%22content%22%3A%7B%22field%22%3A%22consequence.transcript.gene.symbol%22%2C%22value%22%3A%5B%22KRAS%22%5D%7D%7D%5D%7D&size=20&format=json&fields=genomic_dna_change,consequence.transcript.aa_change,consequence.transcript.consequence_type"
```

Returns specific mutations with amino acid changes and consequence types.

### CRC-Specific Project IDs

| Project | Description | Cases |
|---------|-------------|-------|
| TCGA-COAD | Colon Adenocarcinoma | ~460 |
| TCGA-READ | Rectum Adenocarcinoma | ~170 |
| Combined | CRC (both) | ~630 |

### Key CRC Mutation Frequencies (from TCGA)

- **APC:** ~80% of CRC cases
- **TP53:** ~60%
- **KRAS:** ~45%
- **PIK3CA:** ~20%
- **BRAF:** ~10% (V600E)

### Query Pattern for CORA/DEVIL

```
1. Get case count for CRC projects (TCGA-COAD + TCGA-READ)
2. Query top mutated genes to verify known frequencies
3. For specific target: get SSMs with amino acid changes
4. Cross-reference mutation frequency with scoring rubric (Dimension 2: CRC Founding Mutation Context)
```

### Additional: Downloadable Mutation Files

For bulk analysis, GDC provides MAF files via the Data Portal. These contain all somatic mutations per project. Access via: https://portal.gdc.cancer.gov/

### Verification Test -- VERIFY

```bash
# Should return 200 with API status info
curl -sk -o /dev/null -w "%{http_code}" "https://api.gdc.cancer.gov/status"
```

---

## 12. DepMap Portal API (DEVIL -- cell line dependencies)

DEVIL uses DepMap for cell line dependency data (CERES/Chronos scores) to validate or challenge target hypotheses. DepMap provides genome-wide CRISPR screen results across ~1,000 cancer cell lines.

### Base URL
`https://depmap.org/portal/api`

### Rate Limits
No documented limits. No authentication required.

### Authentication
None required. Public API.

### Download dependency data

Note: DepMap primarily uses downloadable datasets rather than a REST API for detailed queries.
Downloads page: https://depmap.org/portal/download/all/
Key files:
- **CRISPRGeneEffect.csv** — Chronos dependency scores per gene per cell line
- **Model.csv** — Cell line metadata (lineage, primary disease, subtype)

### API endpoints for quick lookups

```bash
# Search for CRISPR dependency datasets
curl -sk "https://depmap.org/portal/api/v1/dataset/search?query=CRISPRGeneEffect"
```

Returns dataset IDs for programmatic access.

### CRC Cell Lines in DepMap (Bowel lineage)

| Cell Line | KRAS | BRAF | MSI Status | DepMap ID |
|-----------|------|------|------------|-----------|
| SW480 | G12V | WT | MSS | ACH-000957 |
| HT29 | WT | V600E | MSS | ACH-000552 |
| HCT116 | G13D | WT | MSI-H | ACH-000971 |
| LoVo | G13D | WT | MSI-H | ACH-000634 |
| DLD-1 | G13D | WT | MSI-H | ACH-000311 |
| SW620 | G12V | WT | MSS | ACH-000956 |
| Caco-2 | WT | WT | MSS | ACH-000233 |
| LS174T | G12D | WT | MSI-H | ACH-000580 |

Total Bowel lineage: ~99 cell line models.

### Dependency Score Interpretation

- Chronos score < -0.5: likely essential/dependent
- Chronos score < -1.0: strongly essential
- Compare CRC lines vs non-CRC lines: CRC-selective dependency if score < -0.5 in >= 70% CRC lines AND > -0.3 in >= 80% non-CRC lines.

### Query Pattern for DEVIL

1. Download or query CRISPRGeneEffect for target gene
2. Filter to Bowel lineage cell lines
3. Check: is dependency driven by only 1-2 outlier lines? (Challenge 1)
4. Check: is dependency present in both MSS and MSI-H CRC lines? (Challenge 5)
5. Compare to non-CRC lines for selectivity assessment

### Verification Test -- VERIFY

```bash
# Should return 200 with dataset search results
curl -sk -o /dev/null -w "%{http_code}" "https://depmap.org/portal/api/v1/dataset/search?query=CRISPR"
```

---

## 13. cBioPortal REST API (ANALYST -- CRC genomic profiles)

ANALYST uses cBioPortal for mutation frequencies, expression z-scores, CNA data, and cross-study comparisons. cBioPortal provides pre-computed genomic analyses across ~400+ cancer studies.

### Base URL
`https://www.cbioportal.org/api`

### Rate Limits
No explicit rate limits. No authentication required. Use client-side throttling (~1-2 req/sec).

### Authentication
None required for public data.

### CRITICAL: cBioPortal Uses POST /fetch Endpoints
cBioPortal GET endpoints paginate silently (default pageSize varies, sometimes returns only 1 record). ALWAYS use POST `/fetch` endpoints for reliable data retrieval.

### CRC Study IDs (Tier 1 — Primary datasets)

| Study ID | Name | Samples |
|----------|------|---------|
| `coadread_tcga_pan_can_atlas_2018` | CRC TCGA PanCancer Atlas | 534 |
| `crc_msk_2017` | Metastatic CRC (MSK) | ~1000+ |
| `coadread_dfci_2016` | CRC (DFCI) | ~600+ |
| `coadread_genentech` | CRC (Genentech) | ~70+ |

### Pattern 1: Gene Mutation Landscape
```bash
curl -sk -X POST "https://www.cbioportal.org/api/mutations/fetch?projection=DETAILED" \
  -H "Content-Type: application/json" \
  -d '{"entrezGeneIds": [3845], "molecularProfileIds": ["coadread_tcga_pan_can_atlas_2018_mutations"]}'
```
Returns: Individual mutation records with proteinChange, mutationType, sampleId.
KRAS result: 223 mutations across 218 samples (40.8% of 534).

### Pattern 2: Cross-Study Comparison (single call)
```bash
curl -sk -X POST "https://www.cbioportal.org/api/mutations/fetch" \
  -H "Content-Type: application/json" \
  -d '{"entrezGeneIds": [3845], "molecularProfileIds": ["coadread_tcga_pan_can_atlas_2018_mutations", "crc_msk_2017_mutations", "coadread_dfci_2016_mutations"]}'
```
Returns: Mutations across all studies. KRAS total: 942 mutations across 923 CRC samples.

### Pattern 3: Top Mutated Genes
```bash
curl -sk -X POST "https://www.cbioportal.org/api/mutated-genes/fetch" \
  -H "Content-Type: application/json" \
  -d '{"studyIds": ["coadread_tcga_pan_can_atlas_2018"]}'
```
Returns: Gene-level alteration frequencies. Top CRC: APC 72.5%, TP53 58.8%, KRAS 40.8%.

### Pattern 4: Expression Z-Scores
```bash
curl -sk -X POST "https://www.cbioportal.org/api/molecular-profiles/coadread_tcga_pan_can_atlas_2018_rna_seq_v2_mrna_median_Zscores/molecular-data/fetch" \
  -H "Content-Type: application/json" \
  -d '{"entrezGeneIds": [3845, 673, 5894], "sampleListId": "coadread_tcga_pan_can_atlas_2018_all"}'
```
Returns: Per-sample z-scores for multiple genes.

### Pattern 5: Hotspot Counts (Pan-Cancer)
```bash
curl -sk -X POST "https://www.cbioportal.org/api/mutation-counts-by-position/fetch" \
  -H "Content-Type: application/json" \
  -d '[{"entrezGeneId": 3845, "proteinPosStart": 12, "proteinPosEnd": 12}]'
```
Returns: Pan-cancer mutation count at position. KRAS G12: 35,735 mutations.

### Entrez Gene ID Mapping (required for most endpoints)
| Gene | Entrez ID |
|------|-----------|
| KRAS | 3845 |
| BRAF | 673 |
| TP53 | 7157 |
| APC | 324 |
| PIK3CA | 5290 |
| EGFR | 1956 |
| SMAD4 | 4089 |
| ERBB2 | 2064 |

Use cBioPortal POST `/api/genes/fetch` with Hugo symbols to resolve IDs dynamically.

### cBioPortal Gotchas
1. GET endpoints paginate silently — always use POST /fetch
2. Molecular profile IDs follow pattern: {studyId}_{datatype} (e.g., _mutations, _gistic, _rna_seq_v2_mrna_median_Zscores)
3. mutation-counts-by-position is pan-cancer only — cannot filter by study
4. Co-expression returns Entrez IDs not gene symbols — needs second call to resolve

### Verification Test -- VERIFY

```bash
curl -sk -o /dev/null -w "%{http_code}" "https://www.cbioportal.org/api/studies?keyword=colorectal&projection=SUMMARY"
```

---

## 14. Open Targets Platform GraphQL API (ANALYST -- target-disease associations)

ANALYST uses Open Targets for pre-computed target-disease association scores, druggability/tractability assessment, known drugs, and safety liabilities. Open Targets aggregates 20 datasources across 7 data types into a single scored API. This is the highest-value single integration — one query replaces 5-10 separate API calls.

### Base URL
`https://api.platform.opentargets.org/api/v4/graphql`

### Rate Limits
No explicit rate limits. No authentication required. Response time ~100-200ms.

### Authentication
None required. Completely open.

### Open Targets CRC Disease IDs (EFO/MONDO)
| ID | Name | Associated Targets | Use |
|------|------|------|------|
| MONDO_0005575 | colorectal cancer | 14,396 | Primary — broadest |
| EFO_0000365 | colorectal adenocarcinoma | 6,932 | When histological specificity needed |
| EFO_1001480 | metastatic colorectal cancer | -- | Drug filtering |

### Template 1: Search / ID Resolution
```bash
curl -sk -X POST "https://api.platform.opentargets.org/api/v4/graphql" \
  -H "Content-Type: application/json" \
  -d '{"query": "{ search(queryString: \"KRAS\", entityNames: [\"target\"]) { total hits { id entity object { ... on Target { id approvedSymbol approvedName } } } } }"}'
```
Returns: Ensembl gene ID mapping. KRAS = ENSG00000133703.

### Template 2: Top CRC-Associated Targets
```bash
curl -sk -X POST "https://api.platform.opentargets.org/api/v4/graphql" \
  -H "Content-Type: application/json" \
  -d '{"query": "{ disease(efoId: \"MONDO_0005575\") { id name associatedTargets(page: {size: 20, index: 0}) { count rows { target { id approvedSymbol } score datatypeScores { id score } } } } }"}'
```
Returns: Top CRC targets ranked by overall score. Top: MSH2 (0.925), MSH6 (0.916), MLH1 (0.915), APC (0.860), KRAS (0.810).

### Template 3: Tractability / Druggability Assessment
```bash
curl -sk -X POST "https://api.platform.opentargets.org/api/v4/graphql" \
  -H "Content-Type: application/json" \
  -d '{"query": "{ target(ensemblId: \"ENSG00000133703\") { id approvedSymbol tractability { label modality value } } }"}'
```
Returns: Boolean flags across 4 modalities (Small Molecule, Antibody, PROTAC, Other Clinical). KRAS: SM approved drug=true, PROTAC literature=true.

### Template 4: Known Drugs
```bash
curl -sk -X POST "https://api.platform.opentargets.org/api/v4/graphql" \
  -H "Content-Type: application/json" \
  -d '{"query": "{ target(ensemblId: \"ENSG00000133703\") { knownDrugs { count rows { drug { id name drugType maximumClinicalTrialPhase } mechanismOfAction disease { id name } } } } }"}'
```
Returns: All drugs for target. KRAS: sotorasib (Phase 4), adagrasib (Phase 4).

### Template 5: Safety Liabilities
```bash
curl -sk -X POST "https://api.platform.opentargets.org/api/v4/graphql" \
  -H "Content-Type: application/json" \
  -d '{"query": "{ target(ensemblId: \"ENSG00000133703\") { safetyLiabilities { event datasource literature url studies { description type } } } }"}'
```

### Template 6: Combo Query (tractability + safety + drugs in one call)
```bash
curl -sk -X POST "https://api.platform.opentargets.org/api/v4/graphql" \
  -H "Content-Type: application/json" \
  -d '{"query": "{ target(ensemblId: \"ENSG00000133703\") { id approvedSymbol approvedName biotype tractability { label modality value } safetyLiabilities { event datasource literature } knownDrugs { count rows { drug { id name drugType maximumClinicalTrialPhase } mechanismOfAction disease { id name } } } } }"}'
```
Single query returns tractability + safety + drugs. Very efficient.

### Open Targets Association Scoring Methodology
- Overall score (0.0-1.0): harmonic sum of datatype scores
- 7 datatypes: genetic_association, somatic_mutation, known_drug, affected_pathway, literature, rna_expression, animal_model
- Score >= 0.8 = very strong multi-evidence; 0.5-0.7 = moderate; < 0.3 = weak/single-source

### Key Ensembl Gene IDs for CRC
| Gene | Ensembl ID |
|------|-----------|
| KRAS | ENSG00000133703 |
| BRAF | ENSG00000157764 |
| TP53 | ENSG00000141510 |
| APC | ENSG00000134982 |
| PIK3CA | ENSG00000121879 |
| EGFR | ENSG00000146648 |
| SMAD4 | ENSG00000141646 |

### Template Approach for ANALYST
Pre-build 6 Open Targets GraphQL query templates with {TARGET_ID} and {DISEASE_ID} placeholders. ANALYST (MiniMax-01) fills in IDs resolved via the Open Targets search endpoint, rather than writing GraphQL from scratch.

### Verification Test -- VERIFY
```bash
curl -sk -X POST "https://api.platform.opentargets.org/api/v4/graphql" \
  -H "Content-Type: application/json" \
  -d '{"query": "{ meta { name version } }"}' -o /dev/null -w "%{http_code}"
```

---

## 15. Human Protein Atlas (DEVIL -- protein-level expression validation)

DEVIL uses HPA for IHC-based protein expression validation (Challenge 7). HPA provides immunohistochemistry staining data across normal and cancer tissues, complementing GTEx mRNA data with actual protein levels.

### Base URLs
- JSON: `https://www.proteinatlas.org/{ENSEMBL_ID}.json`
- XML (for IHC cell-type detail): `https://www.proteinatlas.org/{ENSEMBL_ID}.xml`

### Rate Limits
No documented limits. ~1 req/sec courtesy. No authentication required.

### Authentication
None required.

### Get protein expression data (JSON)
```bash
curl -sk "https://www.proteinatlas.org/ENSG00000133703.json"
```
Returns: Full protein atlas entry with tissue expression, antibody info, subcellular location, RNA expression.

Key fields:
- `Tissue expression` — IHC staining levels per tissue (not detected, low, medium, high)
- `Antibody` — antibody ID, reliability score (Approved > Supported > Uncertain)
- `RNA tissue specificity` — tissue classification
- `Subcellular location` — confirmed localizations

### Get IHC cell-type detail (XML)
```bash
curl -sk "https://www.proteinatlas.org/ENSG00000133703.xml"
```
The XML provides finer-grained IHC data including:
- Staining per cell type within a tissue (e.g., glandular cells vs stromal cells in colon)
- Cancer tissue IHC (separate sections for tumor vs normal)
- Antibody validation details

### CRC-Relevant Tissues to Check
| Tissue | IHC Section | Why |
|--------|-------------|-----|
| Colon | Normal tissue | Baseline protein expression |
| Colorectal cancer | Cancer tissue | Tumor-specific expression |
| Liver | Normal tissue | Hepatotoxicity risk |
| Bone marrow | Normal tissue | Myelosuppression risk |

### Interpretation for DEVIL
- IHC "high" or "medium" in colon tumor + antibody "Approved" = protein confirmed expressed
- IHC "low" or "not detected" in tumor despite high GTEx mRNA = potential post-transcriptional regulation, flag discrepancy
- Antibody reliability "Uncertain" = data unreliable, treat as missing

### Antibody Reliability Hierarchy
1. **Enhanced** — validated with orthogonal methods
2. **Supported** — consistent with RNA expression data
3. **Approved** — standard validation passed
4. **Uncertain** — limited or contradictory validation

### Verification Test -- VERIFY
```bash
curl -sk -o /dev/null -w "%{http_code}" "https://www.proteinatlas.org/ENSG00000133703.json"
```

---

## 16. STRING Database API (DEVIL -- protein interaction networks)

DEVIL uses STRING for pathway redundancy and compensatory network analysis (Challenge 8). STRING provides protein-protein interaction confidence scores and functional enrichment data.

### Base URL
`https://string-db.org/api`

### Rate Limits
~1 req/sec courtesy limit. No authentication required.

### Authentication
None required.

### Get interaction partners
```bash
curl -sk "https://string-db.org/api/json/interaction_partners?identifiers=KRAS&species=9606&required_score=700&limit=20"
```
Parameters:
- `identifiers`: gene name(s) — STRING resolves to protein IDs
- `species`: 9606 = Homo sapiens
- `required_score`: minimum confidence (0-1000). 700 = high confidence, 900 = highest
- `limit`: max partners to return

Returns: Array of interaction objects with:
- `preferredName_A`, `preferredName_B`: gene symbols
- `score`: combined confidence score (0-1000)
- `nscore`, `fscore`, `pscore`, `ascore`, `escore`, `dscore`, `tscore`: individual evidence scores (neighborhood, fusion, phylogenetic, text-mining, experimental, database, coexpression)

### Get functional enrichment
```bash
curl -sk "https://string-db.org/api/json/enrichment?identifiers=KRAS&species=9606"
```
Returns: Enriched GO terms, KEGG pathways, Reactome pathways for the query gene and its network.
Key fields: `term`, `description`, `category` (Process, Component, Function, KEGG, Reactome), `p_value`, `fdr`.

### Get network image (optional, for dossiers)
```bash
curl -sk "https://string-db.org/api/image/network?identifiers=KRAS%0dBRAF%0dRAF1&species=9606" -o network.png
```

### Interpretation for DEVIL Challenge 8
- Partners with score > 900 sharing same enzymatic function = HIGH redundancy risk
- Partners with score 700-900 in same pathway = MODERATE redundancy risk
- If high-confidence partners are also expressed in CRC (check via GTEx/HPA), the compensation is likely active in tumors
- Example: BRAF inhibition → RAF1 compensation. STRING shows BRAF-RAF1 score > 900.

### Verification Test -- VERIFY
```bash
curl -sk -o /dev/null -w "%{http_code}" "https://string-db.org/api/json/interaction_partners?identifiers=KRAS&species=9606&limit=3"
```

---

## 17. ClinicalTrials.gov API v2

**Used by:** PATENT
**Base URL:** `https://clinicaltrials.gov/api/v2/studies`
**Auth:** None required
**Rate limits:** Undocumented, generous at moderate volume
**Docs:** https://clinicaltrials.gov/data-api/api

### Endpoints

**Search studies:**
```bash
GET /api/v2/studies?query.cond={condition}&filter.overallStatus={status}&filter.phase={phase}&pageSize=50&format=json
```

**Get single study:**
```bash
GET /api/v2/studies/{nctId}?format=json
```

### CRC Query Patterns

**Recruiting Phase I/II CRC trials:**
```bash
curl -s "https://clinicaltrials.gov/api/v2/studies?query.cond=colorectal+cancer&filter.overallStatus=RECRUITING,NOT_YET_RECRUITING&filter.phase=PHASE1,PHASE2&sort=LastUpdatePostDate:desc&pageSize=50&format=json"
```

**Search by target/intervention:**
```bash
curl -s "https://clinicaltrials.gov/api/v2/studies?query.cond=colorectal+cancer&query.intr=KRAS&filter.phase=PHASE1,PHASE2&pageSize=20&format=json"
```

### Key Response Fields

- `protocolSection.identificationModule.nctId` — NCT ID
- `protocolSection.identificationModule.officialTitle` — title
- `protocolSection.sponsorCollaboratorsModule.leadSponsor.name` — sponsor
- `protocolSection.designModule.phases` — phase
- `protocolSection.statusModule.overallStatus` — status
- `protocolSection.armsInterventionsModule.interventions` — interventions
- `protocolSection.designModule.enrollmentInfo.count` — enrollment

### Pagination

Response includes `nextPageToken` if more results. Append `&pageToken={nextPageToken}` to fetch next page.

### Connectivity Test

```bash
curl -s "https://clinicaltrials.gov/api/v2/studies?query.cond=colorectal+cancer&pageSize=1&format=json" | head -c 200
# Expected: JSON with totalCount > 0
```

---

## 18. bioRxiv/medRxiv API

**Used by:** SCOUT-LIT
**Base URL:** `https://api.biorxiv.org` / `https://api.medrxiv.org`
**Auth:** None required
**Rate limits:** Undocumented, reasonable use
**Docs:** https://api.biorxiv.org

### Endpoints

**Get papers by date range:**
```bash
GET /details/{server}/{start_date}/{end_date}/{cursor}/{per_page}
```

- `server`: `biorxiv` or `medrxiv`
- Date format: `YYYY-MM-DD`
- `cursor`: offset (0-based)
- `per_page`: results per page (max 100)

### CRC Query Pattern

bioRxiv and medRxiv APIs do not support keyword search — they return all papers in a date range. SCOUT-LIT must:
1. Fetch recent papers (last 7 days)
2. Scan titles and abstracts for CRC relevance locally
3. Score relevant hits using standard 1-10 scale

```bash
# bioRxiv papers from last 7 days
curl -s "https://api.biorxiv.org/details/biorxiv/2026-03-03/2026-03-10/0/100"

# medRxiv papers from last 7 days
curl -s "https://api.medrxiv.org/details/medrxiv/2026-03-03/2026-03-10/0/100"
```

### Key Response Fields

- `collection[].doi` — DOI
- `collection[].title` — title
- `collection[].authors` — author string
- `collection[].abstract` — full abstract
- `collection[].category` — subject category
- `collection[].date` — publication date
- `collection[].version` — preprint version

### Connectivity Test

```bash
curl -s "https://api.biorxiv.org/details/biorxiv/2026-03-01/2026-03-10/0/1" | head -c 200
# Expected: JSON with collection array containing at least 1 entry
```

---

## 19. OpenAlex API

**Used by:** SCOUT-DATA
**Base URL:** `https://api.openalex.org`
**Auth:** None required (add `mailto` for polite pool: 100k req/day)
**Rate limits:** 10 req/s (default), 100k req/day (polite pool with mailto)
**Docs:** https://docs.openalex.org

### Endpoints

**Search works:**
```bash
GET /works?search={query}&per_page=50&mailto={email}
```

**Get work by DOI:**
```bash
GET /works/doi:{doi}&mailto={email}
```

**Citation network (papers citing a work):**
```bash
GET /works?filter=cites:{openalex_work_id}&per_page=50&mailto={email}
```

**Author search:**
```bash
GET /authors?search={name}&per_page=10&mailto={email}
```

### CRC Query Patterns

**Search for target in CRC context:**
```bash
curl -s "https://api.openalex.org/works?search=KRAS+colorectal+cancer+drug+target&per_page=50&mailto=acesalster@gmail.com"
```

**Get most-cited CRC works:**
```bash
curl -s "https://api.openalex.org/works?filter=concepts.id:C71924100&per_page=50&sort=cited_by_count:desc&mailto=acesalster@gmail.com"
```

### Key Response Fields

- `results[].doi` — DOI
- `results[].title` — title
- `results[].authorships[].author.display_name` — authors
- `results[].authorships[].institutions[].display_name` — institutions
- `results[].cited_by_count` — citation count
- `results[].concepts[].display_name` — topic concepts
- `results[].open_access.is_oa` — open access status
- `results[].publication_date` — date

### Connectivity Test

```bash
curl -s "https://api.openalex.org/works?search=colorectal+cancer&per_page=1&mailto=acesalster@gmail.com" | head -c 200
# Expected: JSON with meta.count > 0
```

---

## 20. Quick Connectivity Test (All 21 Data Sources) -- VERIFY

Run all twenty-one tests after server setup to confirm API access (Google Scholar and Google Search use web_search tool — not testable via curl):

```bash
echo "=== 1. PubMed ESearch ==="
curl -sk -o /dev/null -w "%{http_code}" "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pubmed&retmode=json&retmax=1&term=colorectal+cancer"

echo -e "\n=== 2. PMC OA Service ==="
curl -sk -o /dev/null -w "%{http_code}" "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?id=PMC5334499"

echo -e "\n=== 3. Europe PMC ==="
curl -sk -o /dev/null -w "%{http_code}" "https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=colorectal+cancer&format=json&pageSize=1"

echo -e "\n=== 4. Semantic Scholar ==="
curl -sk -o /dev/null -w "%{http_code}" "https://api.semanticscholar.org/graph/v1/paper/search?query=colorectal+cancer&limit=1"

echo -e "\n=== 5. GTEx Portal ==="
curl -sk -o /dev/null -w "%{http_code}" "https://gtexportal.org/api/v2/expression/medianGeneExpression?gencodeId=ENSG00000133703.14&tissueSiteDetailId=Colon_Sigmoid&datasetId=gtex_v10"

echo -e "\n=== 6. PubChem (E-utilities) ==="
curl -sk -o /dev/null -w "%{http_code}" "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pcassay&term=KRAS+AND+colorectal&retmode=json"

echo -e "\n=== 7. NCBI Gene ==="
curl -sk -o /dev/null -w "%{http_code}" "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=gene&term=KRAS+AND+human%5Borgn%5D&retmode=json"

echo -e "\n=== 8. ClinVar ==="
curl -sk -o /dev/null -w "%{http_code}" "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=clinvar&term=KRAS+AND+colorectal+cancer&retmode=json"

echo -e "\n=== 9. ChEMBL ==="
curl -sk -o /dev/null -w "%{http_code}" "https://www.ebi.ac.uk/chembl/api/data/target/search.json?q=KRAS&limit=1"

echo -e "\n=== 10. UniProt ==="
curl -sk -o /dev/null -w "%{http_code}" "https://rest.uniprot.org/uniprotkb/search?query=gene_exact:KRAS+AND+organism_id:9606+AND+reviewed:true&format=json&size=1"

echo -e "\n=== 11. GDC/TCGA ==="
curl -sk -o /dev/null -w "%{http_code}" "https://api.gdc.cancer.gov/status"

echo -e "\n=== 12. DepMap ==="
curl -sk -o /dev/null -w "%{http_code}" "https://depmap.org/portal/api/v1/dataset/search?query=CRISPR"

echo -e "\n=== 13. cBioPortal ==="
curl -sk -o /dev/null -w "%{http_code}" "https://www.cbioportal.org/api/studies?keyword=colorectal&projection=SUMMARY"

echo -e "\n=== 14. Open Targets ==="
curl -sk -X POST -o /dev/null -w "%{http_code}" "https://api.platform.opentargets.org/api/v4/graphql" -H "Content-Type: application/json" -d '{"query": "{ meta { name version } }"}'

echo -e "\n=== 15. Human Protein Atlas ==="
curl -sk -o /dev/null -w "%{http_code}" "https://www.proteinatlas.org/ENSG00000133703.json"

echo -e "\n=== 16. STRING ==="
curl -sk -o /dev/null -w "%{http_code}" "https://string-db.org/api/json/interaction_partners?identifiers=KRAS&species=9606&limit=3"

echo -e "\n=== 17. ClinicalTrials.gov API v2 ==="
curl -sk -o /dev/null -w "%{http_code}" "https://clinicaltrials.gov/api/v2/studies?query.cond=colorectal+cancer&pageSize=1&format=json"

echo -e "\n=== 18. bioRxiv ==="
curl -sk -o /dev/null -w "%{http_code}" "https://api.biorxiv.org/details/biorxiv/2026-03-01/2026-03-10/0/1"

echo -e "\n=== 19. OpenAlex ==="
curl -sk -o /dev/null -w "%{http_code}" "https://api.openalex.org/works?search=colorectal+cancer&per_page=1&mailto=acesalster@gmail.com"

# Expected: all return 200
# Note: Google Scholar and Google Search use web_search tool, not testable via curl
```
